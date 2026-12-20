import Foundation

/// Acquisition parameters prepared for display, in Ukrainian.
///
/// A row is present only when its key exists in the descriptor and is not empty.
/// A value that is not a valid number is shown as written in the file.
public struct MeasurementParameters: Equatable, Sendable {
    public struct Row: Equatable, Sendable, Identifiable {
        public let label: String
        public let value: String
        public var id: String { label }

        public init(label: String, value: String) {
            self.label = label
            self.value = value
        }
    }

    public let rows: [Row]

    public init(rows: [Row]) {
        self.rows = rows
    }

    public init(descriptor: BES3TDescriptor) {
        let fieldUnit = FieldUnit(rawValue: descriptor.string("XUNI") ?? "")
        var rows: [Row] = []

        func add(_ label: String, _ value: String?) {
            if let value, !value.isEmpty { rows.append(Row(label: label, value: value)) }
        }

        add("Назва", descriptor.string("TITL"))

        let dateTime = [descriptor.string("DATE"), descriptor.string("TIME")]
            .compactMap { $0 }
            .joined(separator: " ")
        add("Дата і час", dateTime)

        add("Частота НВЧ ν", Self.format(descriptor, "MWFQ") { hertz in
            UkrainianNumber.fixed(hertz / 1e9, fractionDigits: 6) + " ГГц"
        })

        add("Потужність НВЧ P", Self.format(descriptor, "MWPW") { watts in
            UkrainianNumber.significant(watts * 1e3, maxDigits: 4) + " мВт"
        })

        add("Амплітуда модуляції", Self.format(descriptor, "B0MA") { tesla in
            let unit = fieldUnit ?? .millitesla
            return UkrainianNumber.significant(tesla * unit.perTesla, maxDigits: 4) + " " + unit.symbol
        })

        add("Кількість накопичень", descriptor.string("AVGS").map { text in
            Int(text).map(String.init) ?? text
        })

        add("Розгортка поля", Self.sweep(descriptor))

        add("Зразок", descriptor.string("SAMP"))
        add("Коментар", descriptor.string("CMNT"))

        self.rows = rows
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
