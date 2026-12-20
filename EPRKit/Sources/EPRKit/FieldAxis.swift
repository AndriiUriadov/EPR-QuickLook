import Foundation

/// Linear magnetic field axis of a BES3T dataset (`XTYP` = `IDX`).
///
/// Point `i` lies at `start + i * width / (count - 1)`, so the last point is `start + width`.
public struct FieldAxis: Equatable, Sendable {
    /// `XMIN`, in `unit`.
    public let start: Double
    /// `XWID`, in `unit`.
    public let width: Double
    /// `XPTS`.
    public let count: Int
    /// `XUNI` as written in the file, e.g. `G`.
    public let unit: String

    public init(start: Double, width: Double, count: Int, unit: String) {
        self.start = start
        self.width = width
        self.count = count
        self.unit = unit
    }

    public var end: Double { start + width }

    public func value(at index: Int) -> Double {
        guard count > 1 else { return start }
        return start + width * Double(index) / Double(count - 1)
    }

    public var values: [Double] { (0..<max(count, 0)).map(value(at:)) }

    /// Unit symbol for the user interface (`G` → `Гс`).
    public var unitSymbol: String { FieldUnit(rawValue: unit)?.symbol ?? unit }
}

/// Field units known to the interface.
enum FieldUnit: String {
    case gauss = "G"
    case millitesla = "mT"
    case tesla = "T"

    var symbol: String {
        switch self {
        case .gauss: return "Гс"
        case .millitesla: return "мТл"
        case .tesla: return "Тл"
        }
    }

    /// How many of these units make one tesla.
    var perTesla: Double {
        switch self {
        case .gauss: return 10_000
        case .millitesla: return 1_000
        case .tesla: return 1
        }
    }
}
