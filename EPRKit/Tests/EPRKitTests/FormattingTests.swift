import XCTest
@testable import EPRKit

final class FormattingTests: XCTestCase {
    // MARK: - Field axis

    func testAxisEndpoints() {
        let axis = FieldAxis(start: 3000, width: 400, count: 5, unit: "G")
        XCTAssertEqual(axis.values, [3000, 3100, 3200, 3300, 3400])
        XCTAssertEqual(axis.end, 3400)
        XCTAssertEqual(axis.value(at: 0), 3000)
        XCTAssertEqual(axis.value(at: 4), 3400)
    }

    func testAxisWithSinglePoint() {
        let axis = FieldAxis(start: 10, width: 0, count: 1, unit: "G")
        XCTAssertEqual(axis.values, [10])
    }

    func testUnitSymbols() {
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "G").unitSymbol, "Гс")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "mT").unitSymbol, "мТл")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "T").unitSymbol, "Тл")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "Oe").unitSymbol, "Oe")
    }

    // MARK: - Plurals

    func testPointPlurals() {
        let expected: [Int: String] = [
            1: "точка", 2: "точки", 4: "точки", 5: "точок", 11: "точок", 12: "точок",
            14: "точок", 21: "точка", 22: "точки", 111: "точок", 1024: "точки",
            2048: "точок", 4096: "точок", 8192: "точки",
        ]
        for (count, form) in expected {
            XCTAssertEqual(UkrainianPlural.points(count), form, "\(count)")
        }
    }

    func testSizeMismatchMessage() {
        XCTAssertEqual(
            EPRError.sizeMismatch(expected: 16384, actual: 12000).message,
            "Файл даних пошкоджений: очікувалося 16384 байти, а файл має 12000."
        )
        XCTAssertEqual(UkrainianPlural.bytes(32768), "байтів")
        XCTAssertEqual(UkrainianPlural.bytes(8191), "байт")
    }

    func testEveryErrorHasAMessage() {
        let errors: [EPRError] = [
            .unreadableFile, .emptyFile, .unsupportedFileType("txt"), .unsupportedFileType(""),
            .notADescriptor, .missingKey("XPTS"), .invalidValue(key: "XPTS", value: "x"),
            .unsupported(.twoDimensional), .unsupported(.complexData("CPLX")),
            .unsupported(.numberFormat("F")), .unsupported(.byteOrder("LIT")),
            .unsupported(.axisType("IGD")), .sizeMismatch(expected: 8, actual: 4),
            .invalidDataLength(3), .tooFewPoints(1), .nonFiniteValues, .implausibleValues,
        ]
        for error in errors {
            XCTAssertFalse(error.message.isEmpty)
            XCTAssertEqual(error.localizedDescription, error.message)
        }
        XCTAssertEqual(
            EPRError.unsupported(.twoDimensional).message,
            "Цей тип даних не підтримується: двовимірний набір."
        )
    }

    // MARK: - Parameters

    private func parameters(_ overrides: [String: String?] = [:]) throws -> [String: String] {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(replacing: overrides))
        let rows = MeasurementParameters(descriptor: descriptor).rows
        return Dictionary(uniqueKeysWithValues: rows.map { ($0.label, $0.value) })
    }

    func testParameterRowsAndOrder() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText())
        let rows = MeasurementParameters(descriptor: descriptor).rows
        XCTAssertEqual(rows.map(\.label), [
            "Назва", "Дата і час", "Частота НВЧ ν", "Потужність НВЧ P",
            "Амплітуда модуляції", "Кількість накопичень", "Розгортка поля",
        ])
        XCTAssertEqual(rows.map(\.value), [
            "Synthetic test line", "01/02/25 10:20:30", "9,500000 ГГц", "2 мВт",
            "5 Гс", "4", "від 3000 до 3400 Гс, 5 точок",
        ])
    }

    func testPowerAndFrequencyFormatting() throws {
        let values = try parameters(["MWPW": "0.0000125", "MWFQ": "9.4123456e9"])
        XCTAssertEqual(values["Потужність НВЧ P"], "0,0125 мВт")
        XCTAssertEqual(values["Частота НВЧ ν"], "9,412346 ГГц")
        XCTAssertEqual(try parameters(["MWPW": "0.00012345678"])["Потужність НВЧ P"], "0,1235 мВт")
    }

    func testModulationAmplitudeFollowsFieldUnit() throws {
        XCTAssertEqual(try parameters(["XUNI": "'mT'"])["Амплітуда модуляції"], "0,5 мТл")
        XCTAssertEqual(try parameters(["XUNI": "'G'"])["Амплітуда модуляції"], "5 Гс")
        XCTAssertEqual(try parameters(["XUNI": "'Oe'"])["Амплітуда модуляції"], "0,5 мТл")
    }

    func testSweepWithFractionalEnd() throws {
        let values = try parameters(["XMIN": "3100.5", "XWID": "250.33", "XPTS": "1024"])
        XCTAssertEqual(values["Розгортка поля"], "від 3100,5 до 3350,8 Гс, 1024 точки")
    }

    func testMissingAndEmptyKeysAreOmitted() throws {
        let values = try parameters(["MWFQ": nil, "TIME": nil, "AVGS": ""])
        XCTAssertNil(values["Частота НВЧ ν"])
        XCTAssertNil(values["Кількість накопичень"])
        XCTAssertNil(values["Зразок"])
        XCTAssertNil(values["Коментар"])
        XCTAssertEqual(values["Дата і час"], "01/02/25")
    }

    func testSampleAndCommentShownWhenPresent() throws {
        let values = try parameters(["SAMP": "sample A", "CMNT": "first run"])
        XCTAssertEqual(values["Зразок"], "sample A")
        XCTAssertEqual(values["Коментар"], "first run")
    }

    func testNonNumericValuesShownAsWritten() throws {
        let values = try parameters(["MWFQ": "unknown", "MWPW": "n/a", "AVGS": "few"])
        XCTAssertEqual(values["Частота НВЧ ν"], "unknown")
        XCTAssertEqual(values["Потужність НВЧ P"], "n/a")
        XCTAssertEqual(values["Кількість накопичень"], "few")
    }
}
