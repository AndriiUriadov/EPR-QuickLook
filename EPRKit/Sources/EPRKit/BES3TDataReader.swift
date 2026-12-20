import Foundation

/// Reads intensities from a BES3T data file (`.DTA`).
public enum BES3TDataReader {
    /// Reads the data as described by `layout`; the file size must match it exactly.
    public static func read(_ data: Data, layout: DataLayout) throws -> [Double] {
        guard !data.isEmpty else { throw EPRError.emptyFile }
        guard data.count == layout.expectedByteCount else {
            throw EPRError.sizeMismatch(expected: layout.expectedByteCount, actual: data.count)
        }
        return try decode(data, count: layout.pointCount)
    }

    /// Reads the data without a descriptor, assuming the format of Bruker Xenon files:
    /// 64-bit floats, big-endian, point count = file size / 8.
    public static func readAssumingDefaultFormat(_ data: Data) throws -> [Double] {
        guard !data.isEmpty else { throw EPRError.emptyFile }
        guard data.count % DataLayout.bytesPerPoint == 0 else {
            throw EPRError.invalidDataLength(data.count)
        }
        let count = data.count / DataLayout.bytesPerPoint
        guard count >= 2 else { throw EPRError.tooFewPoints(count) }
        return try decode(data, count: count)
    }

    private static func decode(_ data: Data, count: Int) throws -> [Double] {
        var values = [Double](repeating: 0, count: count)
        var allFinite = true
        data.withUnsafeBytes { raw in
            for index in 0..<count {
                let bits = raw.loadUnaligned(fromByteOffset: index * DataLayout.bytesPerPoint, as: UInt64.self)
                let value = Double(bitPattern: UInt64(bigEndian: bits))
                if !value.isFinite { allFinite = false }
                values[index] = value
            }
        }
        guard allFinite else { throw EPRError.nonFiniteValues }
        return values
    }
}
