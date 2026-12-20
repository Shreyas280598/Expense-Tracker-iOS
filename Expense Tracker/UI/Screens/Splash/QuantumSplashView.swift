import SwiftUI

struct QuantumSplashView: View {
    let dynamicAccent: Bool
    let onFinished: () -> Void

    @State private var outerRotation: Double = 0
    @State private var innerRotation: Double = 0
    @State private var iconScale: CGFloat = 0.72
    @State private var contentOpacity: Double = 0
    @State private var pulseOpacity: Double = 0.45

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

            VStack(spacing: 28) {
                ZStack {
                    // Ambient halo
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    FinTechTheme.emerald.opacity(pulseOpacity * 0.45),
                                    FinTechTheme.cyan.opacity(pulseOpacity * 0.2),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 20,
                                endRadius: 150
                            )
                        )
                        .frame(width: 280, height: 280)

                    // Outer rotating orbital ring
                    Circle()
                        .trim(from: 0.08, to: 0.92)
                        .stroke(
                            AngularGradient(
                                colors: [
                                    FinTechTheme.emerald.opacity(0.1),
                                    FinTechTheme.emerald,
                                    FinTechTheme.cyan,
                                    FinTechTheme.indigo.opacity(0.2)
                                ],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                        )
                        .frame(width: 210, height: 210)
                        .rotationEffect(.degrees(outerRotation))

                    // Inner counter-rotating orbital ring
                    Circle()
                        .trim(from: 0.15, to: 0.85)
                        .stroke(
                            AngularGradient(
                                colors: [
                                    FinTechTheme.indigo.opacity(0.1),
                                    FinTechTheme.cyan,
                                    FinTechTheme.indigo
                                ],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [8, 8])
                        )
                        .frame(width: 170, height: 170)
                        .rotationEffect(.degrees(innerRotation))

                    // Same App Icon inside the orbital rings
                    Image("SplashIcon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 118, height: 118)
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(.white.opacity(0.28), lineWidth: 1)
                        }
                        .shadow(color: FinTechTheme.emerald.opacity(0.35), radius: 20, y: 10)
                        .scaleEffect(iconScale)
                }

                VStack(spacing: 6) {
                    Text("Expense Tracker")
                        .font(.title2.bold())
                    Text("Quantum FinTech Telemetry")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .opacity(contentOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                iconScale = 1.0
                contentOpacity = 1.0
            }
            withAnimation(.linear(duration: 3.2).repeatForever(autoreverses: false)) {
                outerRotation = 360
            }
            withAnimation(.linear(duration: 2.6).repeatForever(autoreverses: false)) {
                innerRotation = -360
            }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                pulseOpacity = 0.85
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.easeOut(duration: 0.35)) {
                onFinished()
            }
        }
    }
}
