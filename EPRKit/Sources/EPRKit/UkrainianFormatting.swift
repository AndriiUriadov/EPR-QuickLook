import Foundation

/// Ukrainian plural forms for counted nouns.
enum UkrainianPlural {
    /// Picks the form for `count`: one ("1 точка"), few ("2 точки"), many ("5 точок").
    static func form(_ count: Int, one: String, few: String, many: String) -> String {
        let n = abs(count)
        let lastTwo = n % 100
        let last = n % 10
        if (11...14).contains(lastTwo) { return many }
        if last == 1 { return one }
        if (2...4).contains(last) { return few }
        return many
    }

    static func points(_ count: Int) -> String {
        form(count, one: "точка", few: "точки", many: "точок")
    }

    static func bytes(_ count: Int) -> String {
        form(count, one: "байт", few: "байти", many: "байтів")
    }
}

/// Number formatting with the Ukrainian decimal comma, independent of the system language.
enum UkrainianNumber {
    static let locale = Locale(identifier: "uk_UA")

    /// Fixed number of digits after the decimal comma.
    static func fixed(_ value: Double, fractionDigits: Int) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(fractionDigits))
                .grouping(.never)
                .locale(locale)
        )
    }

    /// Up to `maxDigits` significant digits, trailing zeros dropped.
    static func significant(_ value: Double, maxDigits: Int) -> String {
        value.formatted(
            .number
                .precision(.significantDigits(1...maxDigits))
                .grouping(.never)
                .locale(locale)
        )
    }

    /// Between `0` and `maxFractionDigits` digits after the decimal comma.
    static func compact(_ value: Double, maxFractionDigits: Int) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(0...maxFractionDigits))
                .grouping(.never)
                .locale(locale)
        )
    }
}
