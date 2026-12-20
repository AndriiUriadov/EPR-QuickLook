import XCTest
@testable import EPRKit

/// The interface language and the English texts.
final class LanguageTests: XCTestCase {
    // MARK: - Choice of language

    func testUkrainianWhenItComesFirst() {
        XCTAssertEqual(Language.preferred(for: ["uk-UA"]), .ukrainian)
        XCTAssertEqual(Language.preferred(for: ["uk"]), .ukrainian)
        XCTAssertEqual(Language.preferred(for: ["uk-UA", "en-US"]), .ukrainian)
    }

    func testUkrainianWhenNoEarlierSupportedLanguage() {
        // The standard macOS rule: the first supported language in the list wins.
        XCTAssertEqual(Language.preferred(for: ["pl-PL", "uk-UA", "en-US"]), .ukrainian)
    }

    func testEnglishOtherwise() {
        XCTAssertEqual(Language.preferred(for: ["en-US"]), .english)
        XCTAssertEqual(Language.preferred(for: ["en-GB", "uk-UA"]), .english)
        XCTAssertEqual(Language.preferred(for: ["de-DE"]), .english)
        XCTAssertEqual(Language.preferred(for: ["de-DE", "fr-FR"]), .english)
        XCTAssertEqual(Language.preferred(for: []), .english)
    }

    // MARK: - English texts

    private func englishParameters(_ overrides: [String: String?] = [:]) throws -> MeasurementParameters {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(replacing: overrides))
        return MeasurementParameters(descriptor: descriptor, language: .english)
    }

    func testEnglishParameterRows() throws {
        let rows = try englishParameters().rows
        XCTAssertEqual(rows.map(\.label), [
            "Title", "Date and time", "Microwave frequency ν", "Microwave power P",
            "Modulation amplitude", "Modulation frequency", "Receiver gain",
            "Conversion time", "Number of scans", "Field sweep",
        ])
        XCTAssertEqual(rows.map(\.value), [
            "Synthetic test line", "2025-01-02 10:20:30", "9.500000 GHz", "2 mW",
            "5 G", "50 kHz", "30 dB", "40.96 ms", "4", "from 3000 to 3400 G, 5 points",
        ])
    }

    func testEnglishNumbersUseDecimalPoint() throws {
        let parameters = try englishParameters([
            "MWPW": "0.0000125", "RCTC": "0.01024", "XMIN": "3100.5", "XWID": "250.33", "XPTS": "1",
        ])
        XCTAssertEqual(parameters.value(.power), "0.0125 mW")
        XCTAssertEqual(parameters.value(.timeConstant), "10.24 ms")
        XCTAssertEqual(parameters.value(.sweep), "from 3100.5 to 3350.8 G, 1 point")
        XCTAssertEqual(try englishParameters(["XUNI": "'mT'"]).value(.modulationAmplitude), "0.5 mT")
    }

    func testEnglishDates() {
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "07/09/19", in: .english), "2019-07-09")
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "12/31/2025", in: .english), "2025-12-31")
        XCTAssertNil(MeasurementParameters.date(fromBruker: "02/30/25", in: .english))
        XCTAssertEqual(
            MeasurementParameters.dateTime(date: "07/09/19", time: "08:15:30", in: .english),
            "2019-07-09 08:15:30"
        )
    }

    func testEnglishUnitsAndPlurals() {
        let axis = { (unit: String) in FieldAxis(start: 0, width: 1, count: 2, unit: unit) }
        XCTAssertEqual(axis("G").unitSymbol(in: .english), "G")
        XCTAssertEqual(axis("mT").unitSymbol(in: .english), "mT")
        XCTAssertEqual(axis("T").unitSymbol(in: .english), "T")
        XCTAssertEqual(axis("Oe").unitSymbol(in: .english), "Oe")
        XCTAssertEqual(Plural.points(1, in: .english), "point")
        XCTAssertEqual(Plural.points(21, in: .english), "points")
        XCTAssertEqual(Plural.bytes(1, in: .english), "byte")
        XCTAssertEqual(Plural.bytes(2, in: .english), "bytes")
    }

    func testEnglishErrorMessages() {
        XCTAssertEqual(
            EPRError.sizeMismatch(expected: 16384, actual: 12000).message(in: .english),
            "The data file is damaged: 16384 bytes expected, but the file has 12000."
        )
        XCTAssertEqual(
            EPRError.unsupported(.twoDimensional).message(in: .english),
            "This kind of data is not supported: two-dimensional dataset."
        )
        XCTAssertEqual(EPRError.notADescriptor.message(in: .english), "The file is not a BES3T spectrum descriptor.")
    }

    func testLoaderUsesTheRequestedLanguage() throws {
        let folder = try Fixture.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Fixture.write(Fixture.descriptorText(points: 8), to: folder, name: "short.DSC")
        try Fixture.write(Fixture.dataBytes(Fixture.sampleValues), to: folder, name: "short.DTA")
        let dsc = folder.appendingPathComponent("short.DSC")

        guard case .parametersOnly(let parameters, let note) = try PreviewLoader.load(fileAt: dsc, language: .english) else {
            return XCTFail("expected parameters only")
        }
        XCTAssertEqual(parameters.rows.first?.label, "Title")
        XCTAssertEqual(note, "The data file is damaged: 64 bytes expected, but the file has 40.")
    }
}
