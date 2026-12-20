import XCTest
@testable import EPRKit

final class DecimatorTests: XCTestCase {
    func testShortSeriesIsKeptWhole() {
        let values = [1.0, 3, 2, 5, 4]
        let points = Decimator.minMax(values, buckets: 10)
        XCTAssertEqual(points.map(\.value), values)
        XCTAssertEqual(points.map(\.index), Array(0..<5))
    }

    func testZeroBucketsKeepsEverything() {
        XCTAssertEqual(Decimator.minMax([1, 2, 3], buckets: 0).count, 3)
    }

    func testKeepsExtremesAndOrder() {
        let count = 20_000
        var values = (0..<count).map { sin(Double($0) / 500) }
        values[12_345] = 7
        values[3_210] = -9

        let points = Decimator.minMax(values, buckets: 400)

        XCTAssertLessThanOrEqual(points.count, 800)
        XCTAssertEqual(points.map(\.value).max(), 7)
        XCTAssertEqual(points.map(\.value).min(), -9)
        XCTAssertTrue(points.contains(DecimatedPoint(index: 12_345, value: 7)))
        XCTAssertTrue(points.contains(DecimatedPoint(index: 3_210, value: -9)))
        XCTAssertEqual(points.map(\.index), points.map(\.index).sorted())
        XCTAssertEqual(Set(points.map(\.index)).count, points.count, "no duplicate points")
        for point in points {
            XCTAssertEqual(values[point.index], point.value)
        }
    }

    func testFlatBucketKeepsOnePoint() {
        let values = [Double](repeating: 1, count: 100)
        let points = Decimator.minMax(values, buckets: 10)
        XCTAssertEqual(points.count, 10)
    }
}
