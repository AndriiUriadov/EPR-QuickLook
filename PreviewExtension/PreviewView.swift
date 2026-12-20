import Charts
import EPRKit
import SwiftUI

enum PreviewStyle {
    static let line = Color(nsColor: .systemBlue)
    static let lineWidth: CGFloat = 1.2
    static let locale = Locale(identifier: "uk_UA")
    /// Columns for min-max decimation: one minimum and one maximum per point of width.
    static let chartColumns = 800
}

struct PreviewView: View {
    let state: PreviewState

    var body: some View {
        Group {
            switch state {
            case .content(.full(let spectrum)):
                FullPreview(spectrum: spectrum)
            case .content(.shapeOnly(let values)):
                LineShapeView(values: values)
                    .padding(24)
            case .content(.parametersOnly(let parameters, let note)):
                ParametersOnlyView(parameters: parameters, note: note)
            case .failure(let message):
                MessageView(message: message)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.locale, PreviewStyle.locale)
    }
}

// MARK: - Full mode

private struct FullPreview: View {
    let spectrum: Spectrum

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpectrumChart(spectrum: spectrum)
            ParametersTable(parameters: spectrum.parameters)
        }
        .padding(20)
    }
}

private struct ChartPoint: Identifiable {
    let id: Int
    let field: Double
    let intensity: Double
}

private struct SpectrumChart: View {
    let spectrum: Spectrum
    private let points: [ChartPoint]
    private let fieldDomain: ClosedRange<Double>
    private let intensityDomain: ClosedRange<Double>

    init(spectrum: Spectrum) {
        self.spectrum = spectrum
        points = Decimator.minMax(spectrum.intensity, buckets: PreviewStyle.chartColumns).map {
            ChartPoint(id: $0.index, field: spectrum.axis.value(at: $0.index), intensity: $0.value)
        }
        fieldDomain = Self.domain(spectrum.axis.start, spectrum.axis.end)
        let low = spectrum.intensity.min() ?? 0
        let high = spectrum.intensity.max() ?? 0
        let margin = (high - low) * 0.05
        intensityDomain = Self.domain(low - margin, high + margin)
    }

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("B", point.field),
                y: .value("Інтенсивність", point.intensity)
            )
            .interpolationMethod(.linear)
            .lineStyle(StrokeStyle(lineWidth: PreviewStyle.lineWidth))
            .foregroundStyle(PreviewStyle.line)
        }
        .chartXScale(domain: fieldDomain)
        .chartYScale(domain: intensityDomain)
        .chartYAxis { AxisMarks(position: .leading) }
        .chartXAxisLabel(fieldLabel, position: .bottom, alignment: .center)
        .chartYAxisLabel(intensityLabel, position: .leading, alignment: .center)
        .frame(minHeight: 280)
    }

    private var fieldLabel: String {
        let unit = spectrum.axis.unitSymbol
        return unit.isEmpty ? "B" : "B, \(unit)"
    }

    private var intensityLabel: String {
        "Інтенсивність, \(spectrum.intensityUnit ?? "відн. од.")"
    }

    /// A non-empty range, whatever order or equality of the bounds.
    private static func domain(_ a: Double, _ b: Double) -> ClosedRange<Double> {
        let low = min(a, b)
        let high = max(a, b)
        return low < high ? low...high : (low - 1)...(high + 1)
    }
}

// MARK: - Reduced modes

/// The line shape without axes: the sweep spans the width, the intensity range spans the height.
struct LineShapeView: View {
    let values: [Double]

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let points = LineShape.normalized(values, columns: max(Int(size.width), 1))
            Path { path in
                for (index, point) in points.enumerated() {
                    let location = CGPoint(x: point.x * size.width, y: (1 - point.y) * size.height)
                    if index == 0 {
                        path.move(to: location)
                    } else {
                        path.addLine(to: location)
                    }
                }
            }
            .stroke(PreviewStyle.line, style: StrokeStyle(lineWidth: PreviewStyle.lineWidth, lineJoin: .round))
        }
    }
}

private struct ParametersOnlyView: View {
    let parameters: MeasurementParameters
    let note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Параметри вимірювання")
                .font(.title2.weight(.semibold))
            ParametersTable(parameters: parameters)
            if let note {
                Label(note, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct ParametersTable: View {
    let parameters: MeasurementParameters

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 5) {
            ForEach(parameters.rows) { row in
                GridRow {
                    Text(row.label)
                        .foregroundStyle(.secondary)
                        .gridColumnAlignment(.trailing)
                    Text(row.value)
                        .textSelection(.enabled)
                }
            }
        }
        .font(.system(size: 13))
    }
}

private struct MessageView: View {
    let message: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text(message)
                .font(.title3)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }
}
