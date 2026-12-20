import Charts
import SwiftUI

struct SpendPulseChart: View {
    let points: [DailySpendPoint]
    let currencySymbol: String
    var accentColor: Color = FinTechTheme.emerald
    var height: CGFloat = 150

    private var hasSpend: Bool {
        points.contains { $0.amount > 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !hasSpend {
                VStack(spacing: 6) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("No spend velocity yet")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("Add an expense to illuminate your 7-day pulse.")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .frame(height: height)
            } else {
                Chart(points) { point in
                    AreaMark(
                        x: .value("Day", point.date, unit: .day),
                        y: .value("Spend", point.amount)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [accentColor.opacity(0.32), accentColor.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Day", point.date, unit: .day),
                        y: .value("Spend", point.amount)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .foregroundStyle(accentColor)

                    PointMark(
                        x: .value("Day", point.date, unit: .day),
                        y: .value("Spend", point.amount)
                    )
                    .symbolSize(point.amount > 0 ? 32 : 0)
                    .foregroundStyle(accentColor)
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day)) { value in
                        AxisValueLabel(format: .dateTime.weekday(.narrow))
                            .font(.caption2)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3]))
                        AxisValueLabel {
                            if let num = value.as(Double.self) {
                                Text(AppFormatters.currency(num, symbol: currencySymbol, compact: true))
                                    .font(.caption2)
                                    .monospacedDigit()
                            }
                        }
                    }
                }
                .frame(height: height)
            }
        }
    }
}
