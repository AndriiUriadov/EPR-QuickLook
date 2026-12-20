import Foundation

/// A point of a line shape inside the unit square.
public struct ShapePoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

/// Geometry of a spectrum drawn without axes: the field sweep spans the full width
/// and the intensity range spans the full height.
public enum LineShape {
    /// Decimates `values` to `columns` and maps them into the unit square.
    ///
    /// The first point has `x = 0` and the last one `x = 1`; the minimum has `y = 0`
    /// and the maximum `y = 1`. A flat line lies at `y = 0.5`.
    public static func normalized(_ values: [Double], columns: Int) -> [ShapePoint] {
        guard values.count > 1 else {
            return values.isEmpty ? [] : [ShapePoint(x: 0.5, y: 0.5)]
        }
        let points = Decimator.minMax(values, buckets: columns)
        let low = values.min() ?? 0
        let high = values.max() ?? 0
        let range = high - low
        let lastIndex = Double(values.count - 1)
        return points.map { point in
            ShapePoint(
                x: Double(point.index) / lastIndex,
                y: range > 0 ? (point.value - low) / range : 0.5
            )
        }
    }
}
