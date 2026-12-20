import XCTest
@testable import EPRKit

/// The six cases of the pair table in the specification (FR-4), plus edge cases.
final class PreviewLoaderTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = try Fixture.makeFolder()
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private func writePair(
        name: String = "spectrum",
        descriptor: String = Fixture.descriptorText(),
        values: [Double] = Fixture.sampleValues,
        extensions: (String, String) = ("DSC", "DTA")
    ) throws -> (dsc: URL, dta: URL) {
        let dsc = try Fixture.write(descriptor, to: folder, name: "\(name).\(extensions.0)")
        let dta = try Fixture.write(Fixture.dataBytes(values), to: folder, name: "\(name).\(extensions.1)")
        return (dsc, dta)
    }

    private func assertFull(_ content: PreviewContent, file: StaticString = #filePath, line: UInt = #line) {
        guard case .full(let spectrum) = content else {
            return XCTFail("expected full preview, got \(content)", file: file, line: line)
        }
        XCTAssertEqual(spectrum.intensity, Fixture.sampleValues, file: file, line: line)
        XCTAssertEqual(spectrum.axis, FieldAxis(start: 3000, width: 400, count: 5, unit: "G"), file: file, line: line)
        XCTAssertFalse(spectrum.parameters.rows.isEmpty, file: file, line: line)
    }

    // Row 1: .DTA with a valid descriptor.
    func testDataWithDescriptorIsFull() throws {
        let pair = try writePair()
        assertFull(try PreviewLoader.load(fileAt: pair.dta))
    }

    // Row 2: .DTA whose descriptor is absent, unreadable or not a descriptor.
    func testDataWithoutDescriptorIsShapeOnly() throws {
        let dta = try Fixture.write(Fixture.dataBytes(Fixture.sampleValues), to: folder, name: "alone.DTA")
        XCTAssertEqual(try PreviewLoader.load(fileAt: dta), .shapeOnly(Fixture.sampleValues))
    }

    func testDataWithSandboxDeniedDescriptorIsShapeOnly() throws {
        let pair = try writePair()
        let denyDescriptor: PreviewLoader.FileReader = { url in
            if url.pathExtension.lowercased() == "dsc" { throw CocoaError(.fileReadNoPermission) }
            return try Data(contentsOf: url)
        }
        XCTAssertEqual(try PreviewLoader.load(fileAt: pair.dta, readFile: denyDescriptor), .shapeOnly(Fixture.sampleValues))
    }

    func testDataWithUnrecognisedDescriptorIsShapeOnly() throws {
        let pair = try writePair(descriptor: "not a descriptor at all\n")
        XCTAssertEqual(try PreviewLoader.load(fileAt: pair.dta), .shapeOnly(Fixture.sampleValues))
    }

    // Row 3: .DTA with a descriptor that declares unsupported or mismatching data.
    func testDataWithUnsupportedDescriptorIsAnError() throws {
        let pair = try writePair(descriptor: Fixture.descriptorText(replacing: ["IKKF": "CPLX"]))
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: pair.dta)) { error in
            XCTAssertEqual(error as? EPRError, .unsupported(.complexData("CPLX")))
        }
    }

    func testDataSmallerThanDescribedIsAnError() throws {
        let pair = try writePair(descriptor: Fixture.descriptorText(points: 8))
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: pair.dta)) { error in
            XCTAssertEqual(error as? EPRError, .sizeMismatch(expected: 64, actual: 40))
        }
    }

    // Row 4: .DSC with matching data.
    func testDescriptorWithDataIsFull() throws {
        let pair = try writePair()
        assertFull(try PreviewLoader.load(fileAt: pair.dsc))
    }

    // Row 5: .DSC whose data file is absent or unreadable.
    func testDescriptorWithoutDataIsParametersOnly() throws {
        let dsc = try Fixture.write(Fixture.descriptorText(), to: folder, name: "alone.DSC")
        guard case .parametersOnly(let parameters, let note) = try PreviewLoader.load(fileAt: dsc) else {
            return XCTFail("expected parameters only")
        }
        XCTAssertFalse(parameters.rows.isEmpty)
        XCTAssertNil(note)
    }

    func testDescriptorWithSandboxDeniedDataIsParametersOnly() throws {
        let pair = try writePair()
        let denyData: PreviewLoader.FileReader = { url in
            if url.pathExtension.lowercased() == "dta" { throw CocoaError(.fileReadNoPermission) }
            return try Data(contentsOf: url)
        }
        guard case .parametersOnly(_, let note) = try PreviewLoader.load(fileAt: pair.dsc, readFile: denyData) else {
            return XCTFail("expected parameters only")
        }
        XCTAssertNil(note)
    }

    // Row 6: .DSC whose data cannot be used: the table plus the reason.
    func testDescriptorWithMismatchingDataExplainsWhy() throws {
        let pair = try writePair(descriptor: Fixture.descriptorText(points: 8))
        guard case .parametersOnly(_, let note) = try PreviewLoader.load(fileAt: pair.dsc) else {
            return XCTFail("expected parameters only")
        }
        XCTAssertEqual(note, EPRError.sizeMismatch(expected: 64, actual: 40).message())
    }

    func testDescriptorOfUnsupportedDatasetExplainsWhy() throws {
        let pair = try writePair(descriptor: Fixture.descriptorText(replacing: ["YTYP": "IGD"]))
        guard case .parametersOnly(_, let note) = try PreviewLoader.load(fileAt: pair.dsc) else {
            return XCTFail("expected parameters only")
        }
        XCTAssertEqual(note, EPRError.unsupported(.twoDimensional).message())
    }

    // MARK: - Edge cases

    func testLowerCaseExtensions() throws {
        let pair = try writePair(name: "lower", extensions: ("dsc", "dta"))
        assertFull(try PreviewLoader.load(fileAt: pair.dta))
        assertFull(try PreviewLoader.load(fileAt: pair.dsc))
    }

    func testNameWithSpacesAndDots() throws {
        let pair = try writePair(name: "run 2.5 K, part.1")
        assertFull(try PreviewLoader.load(fileAt: pair.dta))
    }

    func testDescriptorThatIsNotADescriptorIsAnError() throws {
        let dsc = try Fixture.write("plain text\n", to: folder, name: "fake.DSC")
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: dsc)) { error in
            XCTAssertEqual(error as? EPRError, .notADescriptor)
        }
    }

    func testEmptyPreviewedFiles() throws {
        let dsc = try Fixture.write(Data(), to: folder, name: "empty.DSC")
        let dta = try Fixture.write(Data(), to: folder, name: "empty.DTA")
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: dsc)) { error in
            XCTAssertEqual(error as? EPRError, .emptyFile)
        }
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: dta)) { error in
            XCTAssertEqual(error as? EPRError, .emptyFile)
        }
    }

    func testUnreadablePreviewedFile() {
        let missing = folder.appendingPathComponent("missing.DTA")
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: missing)) { error in
            XCTAssertEqual(error as? EPRError, .unreadableFile)
        }
    }

    func testUnsupportedExtension() throws {
        let txt = try Fixture.write("1 2\n", to: folder, name: "spectrum.txt")
        XCTAssertThrowsError(try PreviewLoader.load(fileAt: txt)) { error in
            XCTAssertEqual(error as? EPRError, .unsupportedFileType("txt"))
        }
    }

    func testRandomBytesNeverCrash() throws {
        var generator = SystemRandomNumberGenerator()
        for length in [1, 7, 8, 9, 64, 1000, 4096] {
            let bytes = Data((0..<length).map { _ in UInt8.random(in: 0...255, using: &generator) })
            let dta = try Fixture.write(bytes, to: folder, name: "random\(length).DTA")
            let dsc = try Fixture.write(bytes, to: folder, name: "random\(length).DSC")
            _ = try? PreviewLoader.load(fileAt: dta)
            _ = try? PreviewLoader.load(fileAt: dsc)
        }
    }

    func testCompanionLookupPrefersMatchingCase() throws {
        var requested: [String] = []
        let recorder: PreviewLoader.FileReader = { url in
            requested.append(url.lastPathComponent)
            throw CocoaError(.fileNoSuchFile)
        }
        _ = PreviewLoader.readCompanion(of: folder.appendingPathComponent("a.DTA"), kind: .data, readFile: recorder)
        _ = PreviewLoader.readCompanion(of: folder.appendingPathComponent("b.dsc"), kind: .descriptor, readFile: recorder)
        XCTAssertEqual(requested, ["a.DSC", "a.dsc", "b.dta", "b.DTA"])
    }
}
