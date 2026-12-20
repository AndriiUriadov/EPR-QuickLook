import Foundation

/// Errors raised while reading Bruker BES3T files.
///
/// `message(in:)` is shown to the user as is, in Ukrainian or English.
public enum EPRError: Error, Equatable, Sendable {
    /// The file exists in the request but its contents could not be read.
    case unreadableFile
    /// The file has zero length.
    case emptyFile
    /// The file extension is neither `.dsc` nor `.dta`.
    case unsupportedFileType(String)
    /// A `.DSC` file without the `#DESC` descriptor layer.
    case notADescriptor
    /// A key required to read the data is absent from the descriptor.
    case missingKey(String)
    /// A descriptor key holds a value that cannot be interpreted.
    case invalidValue(key: String, value: String)
    /// The descriptor declares a dataset kind this version does not read.
    case unsupported(UnsupportedFeature)
    /// The `.DTA` size differs from the size declared in the descriptor.
    case sizeMismatch(expected: Int, actual: Int)
    /// Without a descriptor, the `.DTA` size must be a multiple of 8 bytes.
    case invalidDataLength(Int)
    /// Fewer than two points: nothing to draw.
    case tooFewPoints(Int)
    /// The data contain NaN or infinite values.
    case nonFiniteValues
    /// The data contain magnitudes no spectrum has: most likely not BES3T data.
    case implausibleValues

    public enum UnsupportedFeature: Equatable, Sendable {
        case twoDimensional
        case complexData(String)
        case numberFormat(String)
        case byteOrder(String)
        case axisType(String)
    }
}

extension EPRError: LocalizedError {
    public var errorDescription: String? { message() }

    /// User-facing description in the interface language.
    public func message(in language: Language = .preferred) -> String {
        let t = language.text
        switch self {
        case .unreadableFile:
            return t("Не вдалося прочитати файл.", "The file could not be read.")
        case .emptyFile:
            return t("Файл порожній.", "The file is empty.")
        case .unsupportedFileType(let ext):
            return ext.isEmpty
                ? t("Непідтримуваний тип файлу.", "Unsupported file type.")
                : t("Непідтримуваний тип файлу: .\(ext).", "Unsupported file type: .\(ext).")
        case .notADescriptor:
            return t("Файл не розпізнано як опис спектра BES3T.", "The file is not a BES3T spectrum descriptor.")
        case .missingKey(let key):
            return t(
                "В описі спектра немає обов'язкового параметра \(key).",
                "The spectrum descriptor lacks the required parameter \(key)."
            )
        case .invalidValue(let key, let value):
            return t(
                "Некоректне значення параметра \(key): «\(value)».",
                "Invalid value of the parameter \(key): “\(value)”."
            )
        case .unsupported(let feature):
            return t(
                "Цей тип даних не підтримується: \(feature.description(in: language)).",
                "This kind of data is not supported: \(feature.description(in: language))."
            )
        case .sizeMismatch(let expected, let actual):
            let bytes = Plural.bytes(expected, in: language)
            return t(
                "Файл даних пошкоджений: очікувалося \(expected) \(bytes), а файл має \(actual).",
                "The data file is damaged: \(expected) \(bytes) expected, but the file has \(actual)."
            )
        case .invalidDataLength:
            return t(
                "Файл даних пошкоджений: його розмір не відповідає формату даних.",
                "The data file is damaged: its size does not match the data format."
            )
        case .tooFewPoints:
            return t(
                "Файл даних містить замало точок для побудови спектра.",
                "The data file has too few points to draw a spectrum."
            )
        case .nonFiniteValues:
            return t(
                "Файл даних не схожий на спектр: містить некоректні числа.",
                "The data file does not look like a spectrum: it contains invalid numbers."
            )
        case .implausibleValues:
            return t(
                "Файл даних не схожий на спектр: значення мають неправдоподібну величину.",
                "The data file does not look like a spectrum: its values have implausible magnitudes."
            )
        }
    }
}

extension EPRError.UnsupportedFeature {
    func description(in language: Language) -> String {
        let t = language.text
        switch self {
        case .twoDimensional:
            return t("двовимірний набір", "two-dimensional dataset")
        case .complexData:
            return t("комплексні дані", "complex data")
        case .numberFormat(let format):
            return t("формат чисел \(format)", "number format \(format)")
        case .byteOrder(let order):
            return t("порядок байтів \(order)", "byte order \(order)")
        case .axisType(let type):
            return t("нерівномірна вісь поля (\(type))", "non-uniform field axis (\(type))")
        }
    }
}
