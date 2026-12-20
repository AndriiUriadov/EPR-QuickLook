import Foundation

/// Errors raised while reading Bruker BES3T files.
///
/// `message` is shown to the user as is, so it is written in Ukrainian.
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
    public var errorDescription: String? { message }

    /// User-facing description in Ukrainian.
    public var message: String {
        switch self {
        case .unreadableFile:
            return "Не вдалося прочитати файл."
        case .emptyFile:
            return "Файл порожній."
        case .unsupportedFileType(let ext):
            return ext.isEmpty
                ? "Непідтримуваний тип файлу."
                : "Непідтримуваний тип файлу: .\(ext)."
        case .notADescriptor:
            return "Файл не розпізнано як опис спектра BES3T."
        case .missingKey(let key):
            return "В описі спектра немає обов'язкового параметра \(key)."
        case .invalidValue(let key, let value):
            return "Некоректне значення параметра \(key): «\(value)»."
        case .unsupported(let feature):
            return "Цей тип даних не підтримується: \(feature.message)."
        case .sizeMismatch(let expected, let actual):
            return "Файл даних пошкоджений: очікувалося \(expected) \(UkrainianPlural.bytes(expected)), "
                + "а файл має \(actual)."
        case .invalidDataLength:
            return "Файл даних пошкоджений: його розмір не відповідає формату даних."
        case .tooFewPoints:
            return "Файл даних містить замало точок для побудови спектра."
        case .nonFiniteValues:
            return "Файл даних не схожий на спектр: містить некоректні числа."
        case .implausibleValues:
            return "Файл даних не схожий на спектр: значення мають неправдоподібну величину."
        }
    }
}

extension EPRError.UnsupportedFeature {
    var message: String {
        switch self {
        case .twoDimensional:
            return "двовимірний набір"
        case .complexData:
            return "комплексні дані"
        case .numberFormat(let format):
            return "формат чисел \(format)"
        case .byteOrder(let order):
            return "порядок байтів \(order)"
        case .axisType(let type):
            return "нерівномірна вісь поля (\(type))"
        }
    }
}
