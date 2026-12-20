import Foundation

/// Acquisition parameters prepared for display, in Ukrainian.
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

        public var label: String {
            switch self {
            case .title: return "Назва"
            case .dateTime: return "Дата і час"
            case .frequency: return "Частота НВЧ ν"
            case .power: return "Потужність НВЧ P"
            case .modulationAmplitude: return "Амплітуда модуляції"
            case .modulationFrequency: return "Частота модуляції"
            case .receiverGain: return "Підсилення приймача"
            case .timeConstant: return "Стала часу"
            case .conversionTime: return "Час перетворення"
            case .scans: return "Кількість накопичень"
            case .sweep: return "Розгортка поля"
            case .sample: return "Зразок"
            case .comment: return "Коментар"
            }
        }
    }

    public struct Row: Equatable, Sendable, Identifiable {
        public let field: Field
        public let value: String
        public var label: String { field.label }
        public var id: Field { field }

        public init(field: Field, value: String) {
            self.field = field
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

    public init(descriptor: BES3TDescriptor) {
        let fieldUnit = FieldUnit(rawValue: descriptor.string("XUNI") ?? "")
        var values: [Field: String] = [:]

        values[.title] = descriptor.string("TITL")
        values[.dateTime] = Self.dateTime(date: descriptor.string("DATE"), time: descriptor.string("TIME"))

        values[.frequency] = Self.format(descriptor, "MWFQ") { hertz in
            UkrainianNumber.fixed(hertz / 1e9, fractionDigits: 6) + " ГГц"
        }
        values[.power] = Self.format(descriptor, "MWPW") { watts in
            UkrainianNumber.significant(watts * 1e3, maxDigits: 4) + " мВт"
        }
        values[.modulationAmplitude] = Self.format(descriptor, "B0MA") { tesla in
            let unit = fieldUnit ?? .millitesla
            return UkrainianNumber.significant(tesla * unit.perTesla, maxDigits: 4) + " " + unit.symbol
        }
        values[.modulationFrequency] = Self.format(descriptor, "B0MF") { hertz in
            UkrainianNumber.significant(hertz / 1e3, maxDigits: 4) + " кГц"
        }

        values[.receiverGain] = Self.format(descriptor, "RCAG") { decibels in
            UkrainianNumber.compact(decibels, maxFractionDigits: 1) + " дБ"
        }
        // A zero time constant means the filter was not used, so the row is left out.
        if descriptor.double("RCTC") != 0 {
            values[.timeConstant] = Self.format(descriptor, "RCTC") { seconds in
                UkrainianNumber.significant(seconds * 1e3, maxDigits: 4) + " мс"
            }
        }
        values[.conversionTime] = Self.format(descriptor, "SPTP") { seconds in
            UkrainianNumber.significant(seconds * 1e3, maxDigits: 4) + " мс"
        }
        values[.scans] = descriptor.string("AVGS").map { text in
            Int(text).map(String.init) ?? text
        }

        values[.sweep] = Self.sweep(descriptor)
        values[.sample] = descriptor.string("SAMP")
        values[.comment] = descriptor.string("CMNT")

        self.rows = Field.allCases.compactMap { field in
            guard let value = values[field], !value.isEmpty else { return nil }
            return Row(field: field, value: value)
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

    /// "07/09/19" and "08:15:30" become "09.07.2019 08:15:30".
    /// A date that cannot be read is shown as written in the file.
    static func dateTime(date: String?, time: String?) -> String? {
        let shownDate = date.map { ukrainianDate(fromBruker: $0) ?? $0 }
        let parts = [shownDate, time].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " ")
    }

    /// Bruker writes the date as month/day/year (`MM/dd/yy`); a two-digit year means 20yy.
    static func ukrainianDate(fromBruker text: String) -> String? {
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
        return String(format: "%02d.%02d.%04d", day, month, year)
    }

    /// "від 3000 до 3400 Гс, 2048 точок", built from `XMIN`, `XWID`, `XPTS`, `XUNI`.
    private static func sweep(_ descriptor: BES3TDescriptor) -> String? {
        guard let start = descriptor.double("XMIN"), let width = descriptor.double("XWID") else {
            return nil
        }
        let rawUnit = descriptor.string("XUNI") ?? ""
        let unit = FieldUnit(rawValue: rawUnit)?.symbol ?? rawUnit
        var text = "від \(UkrainianNumber.compact(start, maxFractionDigits: 1))"
            + " до \(UkrainianNumber.compact(start + width, maxFractionDigits: 1))"
        if !unit.isEmpty { text += " \(unit)" }
        if let points = descriptor.int("XPTS") {
            text += ", \(points) \(UkrainianPlural.points(points))"
        }
        return text
    }
}
