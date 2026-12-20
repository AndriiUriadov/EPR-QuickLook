import Foundation

/// Builds synthetic BES3T files for tests. All values are invented.
enum Fixture {
    /// Descriptor layer keys of a valid one-dimensional dataset.
    static func descriptorKeys(points: Int) -> [(String, String)] {
        [
            ("DSRC", "EXP"),
            ("BSEQ", "BIG"),
            ("IKKF", "REAL"),
            ("XTYP", "IDX"),
            ("YTYP", "NODATA"),
            ("ZTYP", "NODATA"),
            ("IRFMT", "D"),
            ("XPTS", "\(points)"),
            ("XMIN", "3000.000000"),
            ("XWID", "400.000000"),
            ("TITL", "'Synthetic test line'"),
            ("IRNAM", "'Intensity'"),
            ("XNAM", "'Field'"),
            ("IRUNI", "''"),
            ("XUNI", "'G'"),
        ]
    }

    /// Standard parameter layer keys.
    static let parameterKeys: [(String, String)] = [
        ("OPER", "tester"),
        ("DATE", "01/02/25"),
        ("TIME", "10:20:30"),
        ("CMNT", ""),
        ("SAMP", ""),
        ("EXPT", "CW"),
        ("MWFQ", "9.500000e+09"),
        ("MWPW", "0.002"),
        ("AVGS", "4"),
        ("B0MA", "0.0005"),
        ("B0MF", "50000"),
        ("RCAG", "30"),
        ("RCTC", "0"),
        ("SPTP", "0.04096"),
    ]

    /// Text of a `.DSC` file.
    ///
    /// `replacing` overrides values by key, and a `nil` value removes the key.
    /// `leadingSpace` reproduces files that have a space before `#DESC`.
    static func descriptorText(
        points: Int = 5,
        replacing overrides: [String: String?] = [:],
        leadingSpace: Bool = false,
        deviceLayer: [(String, String)] = []
    ) -> String {
        func render(_ pairs: [(String, String)]) -> [String] {
            pairs.compactMap { key, value in
                let final = overrides.keys.contains(key) ? overrides[key]! : value
                return final.map { "\(key)\t\($0)" }
            }
        }
        var lines = [
            (leadingSpace ? " " : "") + "#DESC\t1.2 * DESCRIPTOR INFORMATION ***********************",
            "*",
            "*\tDataset Type and Format:",
            "*",
        ]
        lines += render(descriptorKeys(points: points))
        lines += ["*", "#SPL\t1.2 * STANDARD PARAMETER LAYER", "*"]
        lines += render(parameterKeys)
        lines += ["*", "#DSL\t1.0 * DEVICE SPECIFIC LAYER", "*", ".DVC     fieldCtrl, 1.0", ""]
        lines += deviceLayer.map { "\($0.0)    \($0.1)" }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Bytes of a `.DTA` file: 64-bit floats, big-endian.
    static func dataBytes(_ values: [Double]) -> Data {
        var data = Data(capacity: values.count * 8)
        for value in values {
            withUnsafeBytes(of: value.bitPattern.bigEndian) { data.append(contentsOf: $0) }
        }
        return data
    }

    /// A derivative-like test line with a known minimum and maximum.
    static let sampleValues: [Double] = [0.0, 2.5, 0.0, -2.5, 0.0]

    /// A fresh temporary folder, removed by the caller.
    static func makeFolder() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("EPRKitTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @discardableResult
    static func write(_ text: String, to folder: URL, name: String) throws -> URL {
        try write(Data(text.utf8), to: folder, name: name)
    }

    @discardableResult
    static func write(_ data: Data, to folder: URL, name: String) throws -> URL {
        let url = folder.appendingPathComponent(name)
        try data.write(to: url)
        return url
    }
}
