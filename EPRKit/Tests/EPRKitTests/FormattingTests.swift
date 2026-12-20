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
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "G").unitSymbol(in: .ukrainian), "Гс")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "mT").unitSymbol(in: .ukrainian), "мТл")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "T").unitSymbol(in: .ukrainian), "Тл")
        XCTAssertEqual(FieldAxis(start: 0, width: 1, count: 2, unit: "Oe").unitSymbol(in: .ukrainian), "Oe")
    }

    // MARK: - Plurals

    func testPointPlurals() {
        let expected: [Int: String] = [
            1: "точка", 2: "точки", 4: "точки", 5: "точок", 11: "точок", 12: "точок",
            14: "точок", 21: "точка", 22: "точки", 111: "точок", 1024: "точки",
            2048: "точок", 4096: "точок", 8192: "точки",
        ]
        for (count, form) in expected {
            XCTAssertEqual(Plural.points(count, in: .ukrainian), form, "\(count)")
        }
    }

    func testSizeMismatchMessage() {
        XCTAssertEqual(
            EPRError.sizeMismatch(expected: 16384, actual: 12000).message(in: .ukrainian),
            "Файл даних пошкоджений: очікувалося 16384 байти, а файл має 12000."
        )
        XCTAssertEqual(Plural.bytes(32768, in: .ukrainian), "байтів")
        XCTAssertEqual(Plural.bytes(8191, in: .ukrainian), "байт")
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
            let ukrainian = error.message(in: .ukrainian)
            let english = error.message(in: .english)
            XCTAssertFalse(ukrainian.isEmpty)
            XCTAssertFalse(english.isEmpty)
            XCTAssertNotEqual(ukrainian, english, "\(error)")
            XCTAssertEqual(error.localizedDescription, error.message())
        }
        XCTAssertEqual(
            EPRError.unsupported(.twoDimensional).message(in: .ukrainian),
            "Цей тип даних не підтримується: двовимірний набір."
        )
    }

    // MARK: - Parameters

    private func parameters(_ overrides: [String: String?] = [:]) throws -> [String: String] {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText(replacing: overrides))
        let rows = MeasurementParameters(descriptor: descriptor, language: .ukrainian).rows
        return Dictionary(uniqueKeysWithValues: rows.map { ($0.label, $0.value) })
    }

    func testParameterRowsAndOrder() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText())
        let rows = MeasurementParameters(descriptor: descriptor, language: .ukrainian).rows
        XCTAssertEqual(rows.map(\.label), [
            "Назва", "Дата і час", "Частота НВЧ ν", "Потужність НВЧ P",
            "Амплітуда модуляції", "Частота модуляції", "Підсилення приймача",
            "Час перетворення", "Кількість накопичень", "Розгортка поля",
        ])
        XCTAssertEqual(rows.map(\.value), [
            "Synthetic test line", "02.01.2025 10:20:30", "9,500000 ГГц", "2 мВт",
            "5 Гс", "50 кГц", "30 дБ", "40,96 мс", "4", "від 3000 до 3400 Гс, 5 точок",
        ])
    }

    func testRowsForFieldsKeepTheRequestedOrder() throws {
        let descriptor = try BES3TDescriptor(text: Fixture.descriptorText())
        let parameters = MeasurementParameters(descriptor: descriptor, language: .ukrainian)
        let picked = parameters.rows([.scans, .sample, .frequency, .dateTime])
        XCTAssertEqual(picked.map(\.field), [.scans, .frequency, .dateTime])
        XCTAssertEqual(parameters.value(.receiverGain), "30 дБ")
        XCTAssertNil(parameters.value(.sample))
    }

    // MARK: - Date

    func testBrukerDateIsMonthDayYear() {
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "07/09/19", in: .ukrainian), "09.07.2019")
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "03/27/21", in: .ukrainian), "27.03.2021")
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "12/31/2025", in: .ukrainian), "31.12.2025")
        XCTAssertEqual(MeasurementParameters.date(fromBruker: "02/29/24", in: .ukrainian), "29.02.2024")
    }

    func testUnreadableDatesAreRejected() {
        for text in ["27/03/21", "02/30/25", "13/01/25", "1/2", "aa/bb/cc", "01/02/123", "", "01//25"] {
            XCTAssertNil(MeasurementParameters.date(fromBruker: text, in: .ukrainian), text)
        }
    }

    func testDateTimeRow() throws {
        XCTAssertEqual(MeasurementParameters.dateTime(date: "07/09/19", time: "08:15:30", in: .ukrainian), "09.07.2019 08:15:30")
        XCTAssertEqual(MeasurementParameters.dateTime(date: "07/09/19", time: nil, in: .ukrainian), "09.07.2019")
        XCTAssertEqual(MeasurementParameters.dateTime(date: nil, time: "08:15:30", in: .ukrainian), "08:15:30")
        XCTAssertEqual(MeasurementParameters.dateTime(date: "yesterday", time: "08:15:30", in: .ukrainian), "yesterday 08:15:30")
        XCTAssertNil(MeasurementParameters.dateTime(date: nil, time: nil, in: .ukrainian))
    }

    // MARK: - Receiver

    func testTimeConstantShownOnlyWhenUsed() throws {
        XCTAssertNil(try parameters()["Стала часу"], "RCTC = 0 means the filter was not used")
        XCTAssertEqual(try parameters(["RCTC": "0.01024"])["Стала часу"], "10,24 мс")
        XCTAssertEqual(try parameters(["RCTC": "1.28"])["Стала часу"], "1280 мс")
        XCTAssertEqual(try parameters(["RCTC": "auto"])["Стала часу"], "auto")
        XCTAssertNil(try parameters(["RCTC": nil])["Стала часу"])
    }

    func testReceiverAndModulationFormatting() throws {
        let values = try parameters(["RCAG": "45", "SPTP": "0.08", "B0MF": "12500"])
        XCTAssertEqual(values["Підсилення приймача"], "45 дБ")
        XCTAssertEqual(values["Час перетворення"], "80 мс")
        XCTAssertEqual(values["Частота модуляції"], "12,5 кГц")
        XCTAssertEqual(try parameters(["SPTP": "0.0335"])["Час перетворення"], "33,5 мс")
        XCTAssertEqual(try parameters(["RCAG": "high"])["Підсилення приймача"], "high")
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
        XCTAssertEqual(values["Дата і час"], "02.01.2025")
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
