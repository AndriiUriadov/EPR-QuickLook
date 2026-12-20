import XCTest
@testable import EPRKit

final class LineShapeTests: XCTestCase {
    func testMapsIntoUnitSquare() {
        let points = LineShape.normalized([2, 6, 4, -2, 2], columns: 100)
        XCTAssertEqual(points.map(\.x), [0, 0.25, 0.5, 0.75, 1])
        XCTAssertEqual(points.map(\.y), [0.5, 1, 0.75, 0, 0.5])
    }

    func testFlatLineSitsInTheMiddle() {
        let points = LineShape.normalized([3, 3, 3], columns: 10)
        XCTAssertEqual(points.map(\.y), [0.5, 0.5, 0.5])
    }

    func testTinyInputs() {
        XCTAssertEqual(LineShape.normalized([], columns: 10), [])
        XCTAssertEqual(LineShape.normalized([7], columns: 10), [ShapePoint(x: 0.5, y: 0.5)])
    }

    func testLargeInputIsDecimatedButKeepsFullRange() {
        let values = (0..<50_000).map { sin(Double($0) / 3000) }
        let points = LineShape.normalized(values, columns: 64)
        XCTAssertLessThanOrEqual(points.count, 128)
        XCTAssertEqual(points.first?.x, 0)
        XCTAssertEqual(points.map(\.y).min(), 0)
        XCTAssertEqual(points.map(\.y).max(), 1)
        XCTAssertTrue(points.allSatisfy { (0...1).contains($0.x) && (0...1).contains($0.y) })
    }

    func testIntensityUnitComesFromDescriptor() throws {
        let folder = try Fixture.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let text = Fixture.descriptorText(replacing: ["IRUNI": "'mV'"])
        try Fixture.write(text, to: folder, name: "unit.DSC")
        let dta = try Fixture.write(Fixture.dataBytes(Fixture.sampleValues), to: folder, name: "unit.DTA")

        guard case .full(let spectrum) = try PreviewLoader.load(fileAt: dta) else {
            return XCTFail("expected full preview")
        }
        XCTAssertEqual(spectrum.intensityUnit, "mV")
    }

    func testEmptyIntensityUnitIsNil() throws {
        let folder = try Fixture.makeFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        try Fixture.write(Fixture.descriptorText(), to: folder, name: "plain.DSC")
        let dta = try Fixture.write(Fixture.dataBytes(Fixture.sampleValues), to: folder, name: "plain.DTA")

        guard case .full(let spectrum) = try PreviewLoader.load(fileAt: dta) else {
            return XCTFail("expected full preview")
        }
        XCTAssertNil(spectrum.intensityUnit)
    }
}
