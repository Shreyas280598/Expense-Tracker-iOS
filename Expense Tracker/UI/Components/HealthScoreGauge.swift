import SwiftUI

struct HealthScoreGauge: View {
    let score: Int
    var size: CGFloat = 86
    var lineWidth: CGFloat = 8
    var dynamicAccent: Bool = true

    private var clampedScore: Int {
        max(0, min(99, score))
    }

    private var progress: Double {
        Double(clampedScore) / 99.0
    }

    private var statusColor: Color {
        if clampedScore == 0 {
            return .secondary
        } else if clampedScore < 40 {
            return FinTechTheme.rose
        } else if clampedScore < 70 {
            return FinTechTheme.amber
        } else {
            return dynamicAccent ? FinTechTheme.emerald : .accentColor
        }
    }

    var body: some View {
        ZStack {
            Canvas { context, canvasSize in
                let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                let radius = (min(canvasSize.width, canvasSize.height) - lineWidth) / 2
                let startAngle = Angle.degrees(135)
                let totalSweep = 270.0

                var trackPath = Path()
                trackPath.addArc(
                    center: center,
                    radius: radius,
                    startAngle: startAngle,
                    endAngle: Angle.degrees(135 + totalSweep),
                    clockwise: false
                )

                context.stroke(
                    trackPath,
                    with: .color(Color.secondary.opacity(0.22)),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )

                // Empty track when score == 0
                if clampedScore > 0 {
                    var activePath = Path()
                    activePath.addArc(
                        center: center,
                        radius: radius,
                        startAngle: startAngle,
                        endAngle: Angle.degrees(135 + totalSweep * progress),
                        clockwise: false
                    )
                    context.stroke(
                        activePath,
                        with: .linearGradient(
                            Gradient(colors: [
                                statusColor,
                                dynamicAccent ? FinTechTheme.cyan : statusColor.opacity(0.8)
                            ]),
                            startPoint: CGPoint(x: 0, y: canvasSize.height),
                            endPoint: CGPoint(x: canvasSize.width, y: 0)
                        ),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                }
            }

            VStack(spacing: 1) {
                Text("\(clampedScore)")
                    .font(.system(size: size * 0.29, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(clampedScore == 0 ? .secondary : .primary)

                Text("IQ")
                    .font(.system(size: size * 0.13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Financial IQ")
        .accessibilityValue("\(clampedScore) out of 99")
    }
}
