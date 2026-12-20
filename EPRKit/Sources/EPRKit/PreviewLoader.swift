import Foundation

/// The two halves of a BES3T pair.
public enum BES3TFileKind: Equatable, Sendable {
    /// `.DSC`: text descriptor with acquisition parameters.
    case descriptor
    /// `.DTA`: binary intensities.
    case data

    /// Detects the kind from the file extension, in any letter case.
    public init?(url: URL) {
        switch url.pathExtension.lowercased() {
        case "dsc": self = .descriptor
        case "dta": self = .data
        default: return nil
        }
    }

    var companionExtension: String {
        switch self {
        case .descriptor: return "dta"
        case .data: return "dsc"
        }
    }
}

/// A spectrum with its field axis and acquisition parameters.
public struct Spectrum: Equatable, Sendable {
    public let intensity: [Double]
    public let axis: FieldAxis
    public let parameters: MeasurementParameters
    /// `IRUNI` from the descriptor, or `nil` when it is empty.
    public let intensityUnit: String?

    public init(
        intensity: [Double],
        axis: FieldAxis,
        parameters: MeasurementParameters,
        intensityUnit: String? = nil
    ) {
        self.intensity = intensity
        self.axis = axis
        self.parameters = parameters
        self.intensityUnit = intensityUnit
    }
}

/// What the preview shows for a file.
public enum PreviewContent: Equatable, Sendable {
    /// Both files of the pair were read: plot with axes and parameters.
    case full(Spectrum)
    /// A `.DTA` whose descriptor could not be read: line shape only.
    case shapeOnly([Double])
    /// A `.DSC` whose data could not be drawn: parameters only, with the reason
    /// when the data file was read but could not be used.
    case parametersOnly(MeasurementParameters, note: String?)
}

/// Decides what to show for a previewed file, following the pair rules of the specification (FR-4).
public enum PreviewLoader {
    public typealias FileReader = (URL) throws -> Data

    /// Texts in the result (parameters, notes) are in `language`.
    public static func load(
        fileAt url: URL,
        language: Language = .preferred,
        readFile: FileReader = { try Data(contentsOf: $0) }
    ) throws -> PreviewContent {
        guard let kind = BES3TFileKind(url: url) else {
            throw EPRError.unsupportedFileType(url.pathExtension)
        }
        let contents: Data
        do {
            contents = try readFile(url)
        } catch {
            throw EPRError.unreadableFile
        }
        let companion = readCompanion(of: url, kind: kind, readFile: readFile)

        switch kind {
        case .data:
            return try loadData(contents, descriptorData: companion, language: language)
        case .descriptor:
            return try loadDescriptor(contents, dataFile: companion, language: language)
        }
    }

    /// Previewing a `.DTA`.
    private static func loadData(_ data: Data, descriptorData: Data?, language: Language) throws -> PreviewContent {
        guard let descriptorData, let descriptor = try? BES3TDescriptor(data: descriptorData) else {
            return .shapeOnly(try BES3TDataReader.readAssumingDefaultFormat(data))
        }
        let layout = try descriptor.dataLayout()
        let intensity = try BES3TDataReader.read(data, layout: layout)
        return .full(Spectrum(
            intensity: intensity,
            axis: layout.axis,
            parameters: MeasurementParameters(descriptor: descriptor, language: language),
            intensityUnit: descriptor.string("IRUNI")
        ))
    }

    /// Previewing a `.DSC`.
    private static func loadDescriptor(_ text: Data, dataFile: Data?, language: Language) throws -> PreviewContent {
        let descriptor = try BES3TDescriptor(data: text)
        let parameters = MeasurementParameters(descriptor: descriptor, language: language)
        guard let dataFile else {
            return .parametersOnly(parameters, note: nil)
        }
        do {
            let layout = try descriptor.dataLayout()
            let intensity = try BES3TDataReader.read(dataFile, layout: layout)
            return .full(Spectrum(
                intensity: intensity,
                axis: layout.axis,
                parameters: parameters,
                intensityUnit: descriptor.string("IRUNI")
            ))
        } catch let error as EPRError {
            return .parametersOnly(parameters, note: error.message(in: language))
        }
    }

    /// Reads the other file of the pair: same name, same folder, other extension.
    ///
    /// The upper-case extension is tried first when the previewed file uses upper case,
    /// so both spellings are found on case-sensitive volumes too.
    /// Returns `nil` when the file is absent or cannot be read (for example, the sandbox denies it).
    static func readCompanion(of url: URL, kind: BES3TFileKind, readFile: FileReader) -> Data? {
        let base = url.deletingPathExtension()
        let lower = kind.companionExtension
        let upper = lower.uppercased()
        let ownIsUpper = url.pathExtension == url.pathExtension.uppercased()
        for ext in ownIsUpper ? [upper, lower] : [lower, upper] {
            if let data = try? readFile(base.appendingPathExtension(ext)) {
                return data
            }
        }
        return nil
    }
}
