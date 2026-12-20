import Foundation

/// Plural forms of counted nouns.
enum Plural {
    /// Ukrainian forms for `count`: one ("1 точка"), few ("2 точки"), many ("5 точок").
    static func ukrainian(_ count: Int, one: String, few: String, many: String) -> String {
        let n = abs(count)
        let lastTwo = n % 100
        let last = n % 10
        if (11...14).contains(lastTwo) { return many }
        if last == 1 { return one }
        if (2...4).contains(last) { return few }
        return many
    }

    static func points(_ count: Int, in language: Language) -> String {
        switch language {
        case .ukrainian: return ukrainian(count, one: "точка", few: "точки", many: "точок")
        case .english: return count == 1 ? "point" : "points"
        }
    }

    static func bytes(_ count: Int, in language: Language) -> String {
        switch language {
        case .ukrainian: return ukrainian(count, one: "байт", few: "байти", many: "байтів")
        case .english: return count == 1 ? "byte" : "bytes"
        }
    }
}

/// Number formatting in the interface language, independent of the system region.
enum NumberText {
    /// Fixed number of digits after the decimal separator.
    static func fixed(_ value: Double, fractionDigits: Int, in language: Language) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(fractionDigits))
                .grouping(.never)
                .locale(language.locale)
        )
    }

    /// Up to `maxDigits` significant digits, trailing zeros dropped.
    static func significant(_ value: Double, maxDigits: Int, in language: Language) -> String {
        value.formatted(
            .number
                .precision(.significantDigits(1...maxDigits))
                .grouping(.never)
                .locale(language.locale)
        )
    }

    /// Between `0` and `maxFractionDigits` digits after the decimal separator.
    static func compact(_ value: Double, maxFractionDigits: Int, in language: Language) -> String {
        value.formatted(
            .number
                .precision(.fractionLength(0...maxFractionDigits))
                .grouping(.never)
                .locale(language.locale)
        )
    }
}
