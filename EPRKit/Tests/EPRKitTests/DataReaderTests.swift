import XCTest
@testable import EPRKit

final class DataReaderTests: XCTestCase {
    private let axis = FieldAxis(start: 3000, width: 400, count: 5, unit: "G")

    func testReadsBigEndianDoublesWithLayout() throws {
        let values = Fixture.sampleValues
        let read = try BES3TDataReader.read(Fixture.dataBytes(values), layout: DataLayout(axis: axis))
        XCTAssertEqual(read, values)
    }

    func testReadsExtremeButFiniteValues() throws {
        let values = [-Double.greatestFiniteMagnitude, -1e-300, 0, 1e-300, Double.greatestFiniteMagnitude]
        XCTAssertEqual(try BES3TDataReader.readAssumingDefaultFormat(Fixture.dataBytes(values)), values)
    }

    func testSizeMismatchWithLayout() {
        let truncated = Fixture.dataBytes(Fixture.sampleValues).prefix(30)
        XCTAssertThrowsError(try BES3TDataReader.read(truncated, layout: DataLayout(axis: axis))) { error in
            XCTAssertEqual(error as? EPRError, .sizeMismatch(expected: 40, actual: 30))
        }
    }

    func testReadsWithoutDescriptor() throws {
        let values = (0..<2048).map { sin(Double($0) / 100) }
        XCTAssertEqual(try BES3TDataReader.readAssumingDefaultFormat(Fixture.dataBytes(values)), values)
    }

    func testDataSliceIsReadFromItsOwnStart() throws {
        let padded = Data([0xFF, 0xFF, 0xFF]) + Fixture.dataBytes(Fixture.sampleValues)
        let slice = padded.dropFirst(3)
        XCTAssertEqual(try BES3TDataReader.readAssumingDefaultFormat(slice), Fixture.sampleValues)
    }

    func testRejectsLengthNotMultipleOfEight() {
        let data = Fixture.dataBytes(Fixture.sampleValues) + Data([0x00])
        XCTAssertThrowsError(try BES3TDataReader.readAssumingDefaultFormat(data)) { error in
            XCTAssertEqual(error as? EPRError, .invalidDataLength(41))
        }
    }

    func testRejectsEmptyFile() {
        XCTAssertThrowsError(try BES3TDataReader.readAssumingDefaultFormat(Data())) { error in
            XCTAssertEqual(error as? EPRError, .emptyFile)
        }
        XCTAssertThrowsError(try BES3TDataReader.read(Data(), layout: DataLayout(axis: axis))) { error in
            XCTAssertEqual(error as? EPRError, .emptyFile)
        }
    }

    func testRejectsSinglePoint() {
        XCTAssertThrowsError(try BES3TDataReader.readAssumingDefaultFormat(Fixture.dataBytes([1.0]))) { error in
            XCTAssertEqual(error as? EPRError, .tooFewPoints(1))
        }
    }

    func testRejectsNonFiniteValues() {
        for bad in [Double.nan, .infinity, -.infinity] {
            let data = Fixture.dataBytes([0, 1, bad, 1, 0])
            XCTAssertThrowsError(try BES3TDataReader.readAssumingDefaultFormat(data)) { error in
                XCTAssertEqual(error as? EPRError, .nonFiniteValues)
            }
            XCTAssertThrowsError(try BES3TDataReader.read(data, layout: DataLayout(axis: axis))) { error in
                XCTAssertEqual(error as? EPRError, .nonFiniteValues)
            }
        }
    }
}
