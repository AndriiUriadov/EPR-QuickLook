import XCTest
@testable import EPRKit

/// Reads every BES3T pair under the folder given in `EPR_SPECTRA_DIR`.
///
/// The data are not part of the repository; without the variable the test is skipped.
/// Run locally with `EPR_SPECTRA_DIR=/path/to/spectra swift test`.
final class RealDataTests: XCTestCase {
    func testEveryPairLoadsInFullMode() throws {
        guard let path = ProcessInfo.processInfo.environment["EPR_SPECTRA_DIR"], !path.isEmpty else {
            throw XCTSkip("EPR_SPECTRA_DIR is not set")
        }
        let root = URL(fileURLWithPath: path, isDirectory: true)
        let files = try spectrumFiles(under: root)
        XCTAssertFalse(files.isEmpty, "no .DSC/.DTA files under EPR_SPECTRA_DIR")

        var failures: [String] = []
        var slowest: (seconds: Double, name: String) = (0, "")
        var pairs = 0

        for url in files {
            let started = Date()
            let content: PreviewContent
            do {
                content = try PreviewLoader.load(fileAt: url, language: .ukrainian)
            } catch {
                failures.append("\(relative(url, to: root)): \(error.localizedDescription)")
                continue
            }
            let seconds = Date().timeIntervalSince(started)
            if seconds > slowest.seconds { slowest = (seconds, relative(url, to: root)) }

            guard case .full(let spectrum) = content else {
                failures.append("\(relative(url, to: root)): not in full mode")
                continue
            }
            if let date = spectrum.parameters.value(.dateTime),
               date.range(of: #"^\d{2}\.\d{2}\.\d{4} \d{2}:\d{2}:\d{2}$"#, options: .regularExpression) == nil {
                failures.append("\(relative(url, to: root)): date not converted (\(date))")
            }
            if case .full(let english)? = try? PreviewLoader.load(fileAt: url, language: .english) {
                if let date = english.parameters.value(.dateTime),
                   date.range(of: #"^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$"#, options: .regularExpression) == nil {
                    failures.append("\(relative(url, to: root)): English date not in ISO form (\(date))")
                }
            } else {
                failures.append("\(relative(url, to: root)): not in full mode in English")
            }
            if spectrum.intensity.count != spectrum.axis.count {
                failures.append("\(relative(url, to: root)): point count differs from the axis")
            }
            if BES3TFileKind(url: url) == .data {
                pairs += 1
                // Without its descriptor the file must give the same line shape (FR-4).
                let alone = try? BES3TDataReader.readAssumingDefaultFormat(Data(contentsOf: url))
                if alone != spectrum.intensity {
                    failures.append("\(relative(url, to: root)): differs when read without the descriptor")
                }
            }
        }

        print("EPR_SPECTRA_DIR: \(files.count) files, \(pairs) pairs, slowest load \(Int(slowest.seconds * 1000)) ms (\(slowest.name))")
        XCTAssertTrue(failures.isEmpty, "\(failures.count) failures:\n" + failures.joined(separator: "\n"))
        XCTAssertLessThan(slowest.seconds, 0.5, "NFR-1: loading must take well under 0.5 s")
    }

    private func spectrumFiles(under root: URL) throws -> [URL] {
        guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else {
            return []
        }
        return enumerator
            .compactMap { $0 as? URL }
            .filter { BES3TFileKind(url: $0) != nil }
            .sorted { $0.path < $1.path }
    }

    private func relative(_ url: URL, to root: URL) -> String {
        String(url.path.dropFirst(root.path.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
