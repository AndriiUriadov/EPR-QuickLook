import XCTest
@testable import EPRKit

final class DescriptorTests: XCTestCase {
    func testParsesKeysAndStripsQuotes() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText())
        XCTAssertEqual(descriptor.string("TITL"), "Synthetic test line")
        XCTAssertEqual(descriptor.string("XUNI"), "G")
        XCTAssertEqual(descriptor.int("XPTS"), 5)
        XCTAssertEqual(descriptor.double("MWFQ"), 9.5e9)
    }

    func testEmptyValuesReadAsNil() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText())
        XCTAssertEqual(descriptor.entries["SAMP"], "")
        XCTAssertNil(descriptor.string("SAMP"))
        XCTAssertNil(descriptor.string("IRUNI"), "'' must read as an empty value")
        XCTAssertNil(descriptor.string("NOPE"))
    }

    func testLeadingSpaceBeforeDescriptorLayer() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(leadingSpace: true))
        XCTAssertEqual(descriptor.int("XPTS"), 5)
    }

    func testWindowsLineEndings() throws {
        let text = Fixture.descriptorText().replacingOccurrences(of: "\n", with: "\r\n")
        let descriptor = try BES3TDescriptor(text: text)
        XCTAssertEqual(descriptor.string("TITL"), "Synthetic test line")
        XCTAssertEqual(descriptor.string("BSEQ"), "BIG")
    }

    func testDeviceLayerDoesNotShadowStandardKeys() throws {
        let text = Fixture.descriptorText(deviceLayer: [("XPTS", "999"), ("Power", "1.0 mW")])
        let descriptor = try BES3TDescriptor(text: text)
        XCTAssertEqual(descriptor.int("XPTS"), 5)
        XCTAssertNil(descriptor.string("Power"))
    }

    func testTextWithoutDescriptorLayerIsRejected() {
        XCTAssertThrowsError(try BES3TDescriptor(text: "Hello\nXPTS 5\n")) { error in
            XCTAssertEqual(error as? EPRError, .notADescriptor)
        }
    }

    func testEmptyFileIsRejected() {
        XCTAssertThrowsError(try BES3TDescriptor(data: Data())) { error in
            XCTAssertEqual(error as? EPRError, .emptyFile)
        }
    }

    func testBinaryGarbageIsRejected() {
        let garbage = Data((0..<512).map { UInt8(truncatingIfNeeded: $0 &* 37) })
        XCTAssertThrowsError(try BES3TDescriptor(data: garbage)) { error in
            XCTAssertEqual(error as? EPRError, .notADescriptor)
        }
    }

    // MARK: - Data layout

    func testLayoutOfSupportedDataset() throws {
        let layout = try BES3TDescriptor(text: Fixture.descriptorText(points: 2048)).dataLayout()
        XCTAssertEqual(layout.pointCount, 2048)
        XCTAssertEqual(layout.expectedByteCount, 2048 * 8)
        XCTAssertEqual(layout.axis, FieldAxis(start: 3000, width: 400, count: 2048, unit: "G"))
    }

    func testLayoutDefaultsForOptionalTypeKeys() throws {
        let text = Fixture.descriptorText(replacing: ["IKKF": nil, "XTYP": nil, "YTYP": nil, "ZTYP": nil])
        XCTAssertNoThrow(try BES3TDescriptor(text: text).dataLayout())
    }

    func testUnsupportedDatasets() throws {
        let cases: [([String: String?], EPRError)] = [
            (["YTYP": "IGD"], .unsupported(.twoDimensional)),
            (["ZTYP": "IDX"], .unsupported(.twoDimensional)),
            (["IKKF": "CPLX"], .unsupported(.complexData("CPLX"))),
            (["XTYP": "IGD"], .unsupported(.axisType("IGD"))),
            (["IRFMT": "F"], .unsupported(.numberFormat("F"))),
            (["BSEQ": "LIT"], .unsupported(.byteOrder("LIT"))),
        ]
        for (overrides, expected) in cases {
            let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(replacing: overrides))
            XCTAssertThrowsError(try descriptor.dataLayout(), "\(overrides)") { error in
                XCTAssertEqual(error as? EPRError, expected)
            }
        }
    }

    func testTwoDimensionalByPointCount() throws {
        var text = Fixture.descriptorText()
        text = text.replacingOccurrences(of: "XPTS\t5", with: "XPTS\t5\nYPTS\t3")
        XCTAssertThrowsError(try BES3TDescriptor(text: text).dataLayout()) { error in
            XCTAssertEqual(error as? EPRError, .unsupported(.twoDimensional))
        }
    }

    func testMissingAndInvalidRequiredKeys() throws {
        let cases: [([String: String?], EPRError)] = [
            (["XPTS": nil], .missingKey("XPTS")),
            (["XMIN": nil], .missingKey("XMIN")),
            (["XWID": nil], .missingKey("XWID")),
            (["IRFMT": nil], .missingKey("IRFMT")),
            (["BSEQ": nil], .missingKey("BSEQ")),
            (["XPTS": "many"], .invalidValue(key: "XPTS", value: "many")),
            (["XPTS": "-4"], .invalidValue(key: "XPTS", value: "-4")),
            (["XPTS": "1"], .tooFewPoints(1)),
            (["XPTS": "1000000000"], .invalidValue(key: "XPTS", value: "1000000000")),
            (["XMIN": "abc"], .invalidValue(key: "XMIN", value: "abc")),
            (["XWID": "nan"], .invalidValue(key: "XWID", value: "nan")),
        ]
        for (overrides, expected) in cases {
            let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(replacing: overrides))
            XCTAssertThrowsError(try descriptor.dataLayout(), "\(overrides)") { error in
                XCTAssertEqual(error as? EPRError, expected)
            }
        }
    }
}
