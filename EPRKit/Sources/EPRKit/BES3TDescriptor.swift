import Foundation

/// Contents of a Bruker BES3T descriptor file (`.DSC`).
///
/// Only the descriptor layer (`#DESC`) and the standard parameter layer (`#SPL`)
/// are collected. The device-specific layer (`#DSL`) and the manipulation history
/// layer (`#MHL`) are skipped, so their keys cannot shadow the standard ones.
public struct BES3TDescriptor: Equatable, Sendable {
    /// Raw values by key, with surrounding single quotes removed.
    public let entries: [String: String]

    public init(data: Data) throws {
        guard !data.isEmpty else { throw EPRError.emptyFile }
        let text = String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .isoLatin1)
            ?? ""
        try self.init(text: text)
    }

    public init(text: String) throws {
        var entries: [String: String] = [:]
        var hasDescriptorLayer = false
        var collecting = true

        for rawLine in text.split(omittingEmptySubsequences: true, whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard let first = line.first, first != "*" else { continue }

            if first == "#" {
                let layer = line.prefix { !$0.isWhitespace }
                switch layer {
                case "#DESC":
                    hasDescriptorLayer = true
                    collecting = true
                case "#SPL":
                    collecting = true
                default:
                    collecting = false
                }
                continue
            }
            guard collecting else { continue }

            let key = String(line.prefix { !$0.isWhitespace })
            let rest = line.dropFirst(key.count).trimmingCharacters(in: .whitespaces)
            if entries[key] == nil {
                entries[key] = Self.unquoted(rest)
            }
        }

        guard hasDescriptorLayer else { throw EPRError.notADescriptor }
        self.entries = entries
    }

    /// Trimmed value, or `nil` when the key is absent or the value is empty.
    public func string(_ key: String) -> String? {
        guard let value = entries[key]?.trimmingCharacters(in: .whitespaces), !value.isEmpty else {
            return nil
        }
        return value
    }

    /// Finite numeric value, or `nil` when absent or not a number.
    public func double(_ key: String) -> Double? {
        guard let text = string(key), let value = Double(text), value.isFinite else { return nil }
        return value
    }

    /// Integer value, or `nil` when absent or not an integer.
    public func int(_ key: String) -> Int? {
        string(key).flatMap { Int($0) }
    }

    private static func unquoted(_ value: String) -> String {
        guard value.count >= 2, value.hasPrefix("'"), value.hasSuffix("'") else { return value }
        return String(value.dropFirst().dropLast())
    }
}

/// How the intensities in the `.DTA` file are laid out.
public struct DataLayout: Equatable, Sendable {
    public let axis: FieldAxis

    public var pointCount: Int { axis.count }

    /// Bytes per point: only 64-bit floats are supported.
    public static let bytesPerPoint = 8

    public var expectedByteCount: Int { pointCount * Self.bytesPerPoint }
}

extension BES3TDescriptor {
    /// Checks that the dataset is one this version can read and returns its layout.
    ///
    /// Supported: one-dimensional (`YTYP`/`ZTYP` = `NODATA`), real (`IKKF` = `REAL`),
    /// 64-bit floats (`IRFMT` = `D`), big-endian (`BSEQ` = `BIG`), linear axis (`XTYP` = `IDX`).
    /// Absent `IKKF`, `XTYP`, `YTYP`, `ZTYP` take these defaults; `IRFMT`, `BSEQ`,
    /// `XPTS`, `XMIN`, `XWID` are required.
    public func dataLayout() throws -> DataLayout {
        let kind = (string("IKKF") ?? "REAL").uppercased()
        guard kind == "REAL" else {
            throw EPRError.unsupported(.complexData(kind))
        }

        for key in ["YTYP", "ZTYP"] {
            let type = (string(key) ?? "NODATA").uppercased()
            guard type == "NODATA" else { throw EPRError.unsupported(.twoDimensional) }
        }
        if let yPoints = int("YPTS"), yPoints > 1 {
            throw EPRError.unsupported(.twoDimensional)
        }

        let axisType = (string("XTYP") ?? "IDX").uppercased()
        guard axisType == "IDX" else { throw EPRError.unsupported(.axisType(axisType)) }

        let format = try required("IRFMT").uppercased()
        guard format == "D" else { throw EPRError.unsupported(.numberFormat(format)) }

        let order = try required("BSEQ").uppercased()
        guard order == "BIG" else { throw EPRError.unsupported(.byteOrder(order)) }

        let pointsText = try required("XPTS")
        guard let points = Int(pointsText), points >= 0 else {
            throw EPRError.invalidValue(key: "XPTS", value: pointsText)
        }
        guard points >= 2 else { throw EPRError.tooFewPoints(points) }
        guard points <= Self.maxPoints else {
            throw EPRError.invalidValue(key: "XPTS", value: pointsText)
        }

        let start = try requiredDouble("XMIN")
        let width = try requiredDouble("XWID")

        return DataLayout(
            axis: FieldAxis(start: start, width: width, count: points, unit: string("XUNI") ?? "")
        )
    }

    /// Upper bound on the point count, so a damaged descriptor cannot ask for a huge allocation.
    static let maxPoints = 100_000_000

    private func required(_ key: String) throws -> String {
        guard let value = string(key) else { throw EPRError.missingKey(key) }
        return value
    }

    private func requiredDouble(_ key: String) throws -> Double {
        let text = try required(key)
        guard let value = Double(text), value.isFinite else {
            throw EPRError.invalidValue(key: key, value: text)
        }
        return value
    }
}
