import Charts
import EPRKit
import SwiftUI

enum PreviewStyle {
    static let line = Color(nsColor: .systemBlue)
    static let lineWidth: CGFloat = 1.2
    /// Columns for min-max decimation: one minimum and one maximum per point of width.
    static let chartColumns = 800
}

struct PreviewView: View {
    let state: PreviewState
    /// The language of every text, also used for numbers on the axes.
    let language: Language

    var body: some View {
        Group {
            switch state {
            case .content(.full(let spectrum)):
                FullPreview(spectrum: spectrum, language: language)
            case .content(.shapeOnly(let values)):
                LineShapeView(values: values)
                    .padding(24)
            case .content(.parametersOnly(let parameters, let note)):
                ParametersOnlyView(parameters: parameters, note: note, language: language)
            case .failure(let message):
                MessageView(message: message)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .environment(\.locale, language.locale)
    }
}

// MARK: - Full mode

private struct FullPreview: View {
    let spectrum: Spectrum
    let language: Language

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SpectrumChart(spectrum: spectrum, language: language)
            // The table keeps its full height in any window; the plot takes what is left.
            ParametersTable(parameters: spectrum.parameters)
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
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
    let language: Language
    private let points: [ChartPoint]
    private let fieldDomain: ClosedRange<Double>
    private let intensityDomain: ClosedRange<Double>

    init(spectrum: Spectrum, language: Language) {
        self.spectrum = spectrum
        self.language = language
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
        Chart {
            // The zero line marks where a first-derivative spectrum crosses the axis.
            if intensityDomain.contains(0) {
                RuleMark(y: .value(language.text(uk: "Нуль", en: "Zero"), 0))
                    .lineStyle(StrokeStyle(lineWidth: 0.8))
                    .foregroundStyle(Color.secondary)
            }
            ForEach(points) { point in
                LineMark(
                    x: .value("B", point.field),
                    y: .value(intensityName, point.intensity)
                )
                .interpolationMethod(.linear)
                .lineStyle(StrokeStyle(lineWidth: PreviewStyle.lineWidth))
                .foregroundStyle(PreviewStyle.line)
            }
        }
        .chartXScale(domain: fieldDomain)
        .chartYScale(domain: intensityDomain)
        .chartYAxis { AxisMarks(position: .leading) }
        .chartXAxisLabel(fieldLabel, position: .bottom, alignment: .center)
        .chartYAxisLabel(position: .leading, alignment: .center) {
            // Swift Charts turns a leading label to read top to bottom;
            // in scientific plots the y label reads bottom to top.
            Text(intensityLabel)
                .rotationEffect(.degrees(180))
        }
        .frame(minHeight: 140)
    }

    private var fieldLabel: String {
        let unit = spectrum.axis.unitSymbol(in: language)
        return unit.isEmpty ? "B" : "B, \(unit)"
    }

    private var intensityName: String {
        language.text(uk: "Інтенсивність", en: "Intensity")
    }

    private var intensityLabel: String {
        let unit = spectrum.intensityUnit ?? language.text(uk: "відн. од.", en: "arb. u.")
        return "\(intensityName), \(unit)"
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
    let language: Language

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: language.text(uk: "Параметри вимірювання", en: "Measurement parameters"))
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

/// Parameters in one grid of four columns, so that the labels of both halves line up:
/// the title on top, microwave and modulation on the left, signal recording and date
/// on the right, field sweep, sample and comment at the bottom. When the two columns do
/// not fit the width, the same rows are shown in one column.
///
/// A missing cell is an unsized clear view, never an empty `Text`: in the Quick Look
/// window an empty text in a baseline-aligned row moved that row half a line up.
private struct ParametersTable: View {
    typealias Field = MeasurementParameters.Field
    typealias Row = MeasurementParameters.Row

    let parameters: MeasurementParameters

    private static let left: [Field] = [.frequency, .power, .modulationAmplitude, .modulationFrequency]
    private static let right: [Field] = [.receiverGain, .timeConstant, .conversionTime, .scans, .dateTime]
    private static let top: [Field] = [.title]
    private static let bottom: [Field] = [.sweep, .sample, .comment]
    private static let rowSpacing: CGFloat = 6

    var body: some View {
        ViewThatFits(in: .horizontal) {
            twoColumns
            oneColumn
        }
        .font(.system(size: 13))
    }

    private var twoColumns: some View {
        let left = parameters.rows(Self.left)
        let right = parameters.rows(Self.right)
        return Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: Self.rowSpacing) {
            ForEach(parameters.rows(Self.top)) { row in
                GridRow {
                    label(row)
                    wideValue(row).gridCellColumns(3)
                }
            }
            ForEach(0..<max(left.count, right.count), id: \.self) { index in
                let leftRow = index < left.count ? left[index] : nil
                let rightRow = index < right.count ? right[index] : nil
                GridRow {
                    label(leftRow)
                    value(leftRow)
                    label(rightRow, leadingInset: 28)
                    value(rightRow)
                }
            }
            ForEach(parameters.rows(Self.bottom)) { row in
                GridRow {
                    label(row)
                    wideValue(row).gridCellColumns(3)
                }
            }
        }
    }

    private var oneColumn: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 10, verticalSpacing: Self.rowSpacing) {
            ForEach(parameters.rows(Self.top + Self.left + Self.right + Self.bottom)) { row in
                GridRow {
                    label(row)
                    wideValue(row)
                }
            }
        }
    }

    /// A label on one line, aligned to the right of its column.
    @ViewBuilder
    private func label(_ row: Row?, leadingInset: CGFloat = 0) -> some View {
        if let row {
            Text(row.label)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize()
                .padding(.leading, leadingInset)
                .gridColumnAlignment(.trailing)
        } else {
            emptyCell
        }
    }

    /// A short value on one line.
    @ViewBuilder
    private func value(_ row: Row?) -> some View {
        if let row {
            Text(row.value)
                .lineLimit(1)
                .fixedSize()
                .textSelection(.enabled)
        } else {
            emptyCell
        }
    }

    /// Takes no space and plays no part in the row height or baseline.
    private var emptyCell: some View {
        Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
    }

    /// Title, field sweep, sample and comment may be long, so they span the table and wrap.
    private func wideValue(_ row: Row) -> some View {
        Text(row.value)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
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
