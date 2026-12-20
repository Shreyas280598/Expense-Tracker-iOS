import SwiftUI

enum FinTechTheme {
    // Primary Quantum FinTech palette
    static let emerald = Color(hex: "#10B981")
    static let cyan = Color(hex: "#06B6D4")
    static let indigo = Color(hex: "#6366F1")
    static let amber = Color(hex: "#F59E0B")
    static let rose = Color(hex: "#F43F5E")
    static let violet = Color(hex: "#8B5CF6")

    static func accentColor(dynamicEnabled: Bool) -> Color {
        dynamicEnabled ? emerald : .accentColor
    }

    static func heroGradient(dynamicEnabled: Bool) -> LinearGradient {
        if dynamicEnabled {
            return LinearGradient(
                colors: [emerald.opacity(0.26), cyan.opacity(0.16), indigo.opacity(0.18)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            return LinearGradient(
                colors: [Color.accentColor.opacity(0.22), Color.secondary.opacity(0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    static func ambientBackground(colorScheme: ColorScheme, dynamicEnabled: Bool) -> some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            if dynamicEnabled {
                RadialGradient(
                    colors: [
                        emerald.opacity(colorScheme == .dark ? 0.16 : 0.08),
                        .clear
                    ],
                    center: .topLeading,
                    startRadius: 20,
                    endRadius: 420
                )
                .ignoresSafeArea()

                RadialGradient(
                    colors: [
                        indigo.opacity(colorScheme == .dark ? 0.14 : 0.06),
                        .clear
                    ],
                    center: .bottomTrailing,
                    startRadius: 20,
                    endRadius: 460
                )
                .ignoresSafeArea()
            }
        }
    }
}

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch cleaned.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 16, 185, 129)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

struct AdaptiveGlassModifier<S: Shape>: ViewModifier {
    let shape: S
    let tint: Color?
    let interactive: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            let baseGlass: Glass = interactive ? .regular.interactive() : .regular
            let finalGlass = tint.map { baseGlass.tint($0) } ?? baseGlass
            content
                .glassEffect(finalGlass, in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay {
                    shape.stroke(.white.opacity(0.18), lineWidth: 0.75)
                }
        }
    }
}

extension View {
    func adaptiveGlass<S: Shape>(
        in shape: S = RoundedRectangle(cornerRadius: 24, style: .continuous),
        tint: Color? = nil,
        interactive: Bool = false
    ) -> some View {
        modifier(AdaptiveGlassModifier(shape: shape, tint: tint, interactive: interactive))
    }

    @ViewBuilder
    func adaptiveGlassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            if prominent {
                self.buttonStyle(.borderedProminent)
            } else {
                self.buttonStyle(.bordered)
            }
        }
    }
}
