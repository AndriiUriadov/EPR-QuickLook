import Foundation

/// Language of every text the extensions show.
public enum Language: String, CaseIterable, Sendable {
    // English comes first: it is the fallback when no supported language is preferred.
    case english = "en"
    case ukrainian = "uk"

    /// The language for the current user: the first of the system languages that is supported.
    ///
    /// This is the rule macOS applies to the bundles' `InfoPlist.strings`, so the preview
    /// speaks the same language as the file type and extension names in Finder and Settings.
    public static var preferred: Language {
        preferred(for: Locale.preferredLanguages)
    }

    /// The language chosen for an ordered list of language identifiers such as `uk-UA`.
    public static func preferred(for languages: [String]) -> Language {
        let supported = allCases.map(\.rawValue)
        let match = Bundle.preferredLocalizations(from: supported, forPreferences: languages).first
        return match.flatMap(Language.init(rawValue:)) ?? .english
    }

    /// Locale for numbers: decimal comma in Ukrainian, decimal point in English.
    public var locale: Locale {
        switch self {
        case .english: return Locale(identifier: "en_US")
        case .ukrainian: return Locale(identifier: "uk_UA")
        }
    }

    /// Picks the text for this language.
    public func text(uk: String, en: String) -> String {
        self == .ukrainian ? uk : en
    }
}
