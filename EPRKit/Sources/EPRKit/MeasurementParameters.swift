import Foundation

/// Acquisition parameters prepared for display in the interface language.
///
/// A row is present only when its key exists in the descriptor and is not empty.
/// A value that is not a valid number is shown as written in the file.
public struct MeasurementParameters: Equatable, Sendable {
    /// What a row shows; the preview uses it to arrange the table.
    public enum Field: String, CaseIterable, Sendable {
        case title
        case dateTime
        case frequency
        case power
        case modulationAmplitude
        case modulationFrequency
        case receiverGain
        case timeConstant
        case conversionTime
        case scans
        case sweep
        case sample
        case comment

        public func label(in language: Language = .preferred) -> String {
            let t = language.text
            switch self {
            case .title: return t("Назва", "Title")
            case .dateTime: return t("Дата і час", "Date and time")
            case .frequency: return t("Частота НВЧ ν", "Microwave frequency ν")
            case .power: return t("Потужність НВЧ P", "Microwave power P")
            case .modulationAmplitude: return t("Амплітуда модуляції", "Modulation amplitude")
            case .modulationFrequency: return t("Частота модуляції", "Modulation frequency")
            case .receiverGain: return t("Підсилення приймача", "Receiver gain")
            case .timeConstant: return t("Стала часу", "Time constant")
            case .conversionTime: return t("Час перетворення", "Conversion time")
            case .scans: return t("Кількість накопичень", "Number of scans")
            case .sweep: return t("Розгортка поля", "Field sweep")
            case .sample: return t("Зразок", "Sample")
            case .comment: return t("Коментар", "Comment")
            }
        }
    }

    public struct Row: Equatable, Sendable, Identifiable {
        public let field: Field
        public let label: String
        public let value: String
        public var id: Field { field }

        public init(field: Field, value: String, language: Language = .preferred) {
            self.field = field
            self.label = field.label(in: language)
            self.value = value
        }
    }

    /// Rows in the order of `Field`.
    public let rows: [Row]

    public init(rows: [Row]) {
        self.rows = rows
    }

    /// The rows for `fields` that are present, in the given order.
    public func rows(_ fields: [Field]) -> [Row] {
        fields.compactMap { field in rows.first { $0.field == field } }
    }

    public func value(_ field: Field) -> String? {
        rows.first { $0.field == field }?.value
    }

    public init(descriptor: BES3TDescriptor, language: Language = .preferred) {
        let fieldUnit = FieldUnit(rawValue: descriptor.string("XUNI") ?? "")
        let t = language.text
        var values: [Field: String] = [:]

        func significant(_ value: Double, _ unit: String) -> String {
            NumberText.significant(value, maxDigits: 4, in: language) + " " + unit
        }

        values[.title] = descriptor.string("TITL")
        values[.dateTime] = Self.dateTime(
            date: descriptor.string("DATE"),
            time: descriptor.string("TIME"),
            in: language
        )

        values[.frequency] = Self.format(descriptor, "MWFQ") { hertz in
            NumberText.fixed(hertz / 1e9, fractionDigits: 6, in: language) + " " + t("ГГц", "GHz")
        }
        values[.power] = Self.format(descriptor, "MWPW") { watts in
            significant(watts * 1e3, t("мВт", "mW"))
        }
        values[.modulationAmplitude] = Self.format(descriptor, "B0MA") { tesla in
            let unit = fieldUnit ?? .millitesla
            return significant(tesla * unit.perTesla, unit.symbol(in: language))
        }
        values[.modulationFrequency] = Self.format(descriptor, "B0MF") { hertz in
            significant(hertz / 1e3, t("кГц", "kHz"))
        }

        values[.receiverGain] = Self.format(descriptor, "RCAG") { decibels in
            NumberText.compact(decibels, maxFractionDigits: 1, in: language) + " " + t("дБ", "dB")
        }
        // A zero time constant means the filter was not used, so the row is left out.
        if descriptor.double("RCTC") != 0 {
            values[.timeConstant] = Self.format(descriptor, "RCTC") { seconds in
                significant(seconds * 1e3, t("мс", "ms"))
            }
        }
        values[.conversionTime] = Self.format(descriptor, "SPTP") { seconds in
            significant(seconds * 1e3, t("мс", "ms"))
        }
        values[.scans] = descriptor.string("AVGS").map { text in
            Int(text).map(String.init) ?? text
        }

        values[.sweep] = Self.sweep(descriptor, in: language)
        values[.sample] = descriptor.string("SAMP")
        values[.comment] = descriptor.string("CMNT")

        self.rows = Field.allCases.compactMap { field in
            guard let value = values[field], !value.isEmpty else { return nil }
            return Row(field: field, value: value, language: language)
        }
    }

    /// Formats a numeric key, or returns its raw text when it is not a number.
    private static func format(
        _ descriptor: BES3TDescriptor,
        _ key: String,
        _ render: (Double) -> String
    ) -> String? {
        guard let text = descriptor.string(key) else { return nil }
        guard let value = Double(text), value.isFinite else { return text }
        return render(value)
    }

    /// "07/09/19" and "08:15:30" become "09.07.2019 08:15:30" in Ukrainian
    /// and "2019-07-09 08:15:30" in English. A date that cannot be read is shown as written.
    static func dateTime(date: String?, time: String?, in language: Language) -> String? {
        let shownDate = date.map { Self.date(fromBruker: $0, in: language) ?? $0 }
        let parts = [shownDate, time].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// Bruker writes the date as month/day/year (`MM/dd/yy`); a two-digit year means 20yy.
    /// Ukrainian shows `dd.MM.yyyy`; English shows ISO 8601 `yyyy-MM-dd`, which reads the same
    /// everywhere, unlike the US and UK orders.
    static func date(fromBruker text: String, in language: Language) -> String? {
        let parts = text.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let month = Int(parts[0]),
              let day = Int(parts[1]),
              let rawYear = Int(parts[2]),
              parts[2].count == 2 || parts[2].count == 4
        else { return nil }
        let year = parts[2].count == 2 ? 2000 + rawYear : rawYear

        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        guard components.isValidDate(in: Calendar(identifier: .gregorian)) else { return nil }

        switch language {
        case .ukrainian: return String(format: "%02d.%02d.%04d", day, month, year)
        case .english: return String(format: "%04d-%02d-%02d", year, month, day)
        }
    }

    /// "від 3000 до 3400 Гс, 2048 точок" or "from 3000 to 3400 G, 2048 points".
    private static func sweep(_ descriptor: BES3TDescriptor, in language: Language) -> String? {
        guard let start = descriptor.double("XMIN"), let width = descriptor.double("XWID") else {
            return nil
        }
        let rawUnit = descriptor.string("XUNI") ?? ""
        let unit = FieldUnit(rawValue: rawUnit)?.symbol(in: language) ?? rawUnit
        let from = NumberText.compact(start, maxFractionDigits: 1, in: language)
        let to = NumberText.compact(start + width, maxFractionDigits: 1, in: language)
        var text = language.text(uk: "від \(from) до \(to)", en: "from \(from) to \(to)")
        if !unit.isEmpty { text += " \(unit)" }
        if let points = descriptor.int("XPTS") {
            text += ", \(points) \(Plural.points(points, in: language))"
        }
        return text
    }
}
