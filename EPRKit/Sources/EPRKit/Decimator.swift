import Foundation

/// A point kept after decimation, with its index in the original array.
public struct DecimatedPoint: Equatable, Sendable {
    public let index: Int
    public let value: Double

    public init(index: Int, value: Double) {
        self.index = index
        self.value = value
    }
}

/// Reduces the number of points to draw while keeping the line shape.
public enum Decimator {
    /// Min-max decimation: splits the data into `buckets` consecutive groups and keeps
    /// the minimum and the maximum of each group, in their original order.
    ///
    /// Peaks survive because every extreme is kept. When there are no more than
    /// `2 * buckets` points, all of them are returned.
    public static func minMax(_ values: [Double], buckets: Int) -> [DecimatedPoint] {
        let count = values.count
        guard buckets > 0, count > 2 * buckets else {
            return values.enumerated().map { DecimatedPoint(index: $0.offset, value: $0.element) }
        }

        var result: [DecimatedPoint] = []
        result.reserveCapacity(2 * buckets)

        for bucket in 0..<buckets {
            let lower = bucket * count / buckets
            let upper = (bucket + 1) * count / buckets
            guard lower < upper else { continue }

            var minIndex = lower
            var maxIndex = lower
            for index in lower..<upper {
                if values[index] < values[minIndex] { minIndex = index }
                if values[index] > values[maxIndex] { maxIndex = index }
            }

            let first = min(minIndex, maxIndex)
            let second = max(minIndex, maxIndex)
            result.append(DecimatedPoint(index: first, value: values[first]))
            if second != first {
                result.append(DecimatedPoint(index: second, value: values[second]))
            }
        }
        return result
    }
}
