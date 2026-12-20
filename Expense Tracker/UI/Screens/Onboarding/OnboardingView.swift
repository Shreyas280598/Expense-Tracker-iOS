import SwiftUI

struct OnboardingView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel: OnboardingViewModel

    init(initialPreferences: UserPreferences) {
        _viewModel = State(initialValue: OnboardingViewModel(preferences: initialPreferences))
    }

    var body: some View {
        ZStack {
            FinTechTheme.ambientBackground(
                colorScheme: colorScheme,
                dynamicEnabled: viewModel.dynamicAccentEnabled
            )

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    if viewModel.currentPage < 3 {
                        Button("Skip") {
                            withAnimation(.snappy) {
                                viewModel.currentPage = 3
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .frame(height: 44)

                TabView(selection: $viewModel.currentPage) {
                    telemetrySlide.tag(0)
                    splitwiseSlide.tag(1)
                    vaultSlide.tag(2)
                    setupSlide.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .indexViewStyle(.page(backgroundDisplayMode: .always))

                bottomControls
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
            }
        }
        .preferredColorScheme(viewModel.selectedTheme.colorScheme)
        .tint(FinTechTheme.accentColor(dynamicEnabled: viewModel.dynamicAccentEnabled))
    }

    // MARK: - Slide 1: Real-time Telemetry & Financial IQ

    private var telemetrySlide: some View {
        ScrollView {
            VStack(spacing: 24) {
                GlassBentoCard(tint: FinTechTheme.emerald.opacity(0.08)) {
                    VStack(spacing: 18) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Financial IQ")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text("Real-Time Telemetry")
                                    .font(.title3.bold())
                            }
                            Spacer()
                            HealthScoreGauge(
                                score: 86,
                                size: 78,
                                dynamicAccent: viewModel.dynamicAccentEnabled
                            )
                        }

                        Divider()

                        HStack(spacing: 12) {
                            previewStatPill(title: "Cash Flow", value: "+$1,840", color: FinTechTheme.emerald)
                            previewStatPill(title: "Burn Rate", value: "$42/day", color: FinTechTheme.cyan)
                            previewStatPill(title: "Savings", value: "34.2%", color: FinTechTheme.indigo)
                        }
                    }
                }

                slideCaption(
                    title: "Clarity at a Glance",
                    subtitle: "Track every account, cash flow pulse, and Financial IQ score in a fluid Liquid Glass workspace."
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
        }
    }

    // MARK: - Slide 2: Splitwise 4-Mode Bill Splitting

    private var splitwiseSlide: some View {
        ScrollView {
            VStack(spacing: 24) {
                GlassBentoCard(tint: FinTechTheme.indigo.opacity(0.08)) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Weekend Trip", systemImage: "person.2.fill")
                                .font(.headline)
                            Spacer()
                            Text("$240.00")
                                .font(.headline.bold())
                                .monospacedDigit()
                        }

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                            ForEach(SplitMode.allCases) { mode in
                                HStack(spacing: 6) {
                                    Image(systemName: mode.systemImage)
                                        .font(.caption)
                                    Text(mode.localizedTitle)
                                        .font(.caption.weight(.semibold))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(FinTechTheme.indigo.opacity(0.14))
                                )
                            }
                        }

                        HStack {
                            Image(systemName: "arrow.right.circle.fill")
                                .foregroundStyle(FinTechTheme.emerald)
                            Text("Alex → You")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("$80.00")
                                .font(.subheadline.bold())
                                .monospacedDigit()
                                .foregroundStyle(FinTechTheme.emerald)
                        }
                        .padding(.top, 4)
                    }
                }

                slideCaption(
                    title: "4-Mode Group Splitting",
                    subtitle: "Split bills Equally, by Exact amount, Percent %, or Shares with cent-accurate debt simplification."
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
        }
    }

    // MARK: - Slide 3: Financial Vault

    private var vaultSlide: some View {
        ScrollView {
            VStack(spacing: 24) {
                GlassBentoCard(tint: FinTechTheme.cyan.opacity(0.08)) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Label("Food & Dining Budget", systemImage: "fork.knife")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("72%")
                                .font(.caption.bold())
                                .monospacedDigit()
                                .foregroundStyle(FinTechTheme.amber)
                        }
                        ProgressView(value: 0.72)
                            .tint(FinTechTheme.amber)

                        Divider()

                        HStack {
                            Label("Emergency Fund", systemImage: "shield.checkered")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("+100 Boost")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(FinTechTheme.emerald.opacity(0.18)))
                                .foregroundStyle(FinTechTheme.emerald)
                        }

                        Divider()

                        HStack {
                            Label("Cloud Storage", systemImage: "repeat.circle.fill")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("1-Tap Pay")
                                .font(.caption.bold())
                                .foregroundStyle(FinTechTheme.cyan)
                        }
                    }
                }

                slideCaption(
                    title: "Your Financial Vault",
                    subtitle: "Guard monthly budgets with smart alerts, boost savings goals, and pay subscriptions in one tap."
                )
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
        }
    }

    // MARK: - Slide 4: Personalization

    private var setupSlide: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Make It Yours")
                        .font(.title2.bold())
                    Text("Starts completely clean — zero sample clutter.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                GlassBentoCard {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Your Name")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            TextField("Optional display name", text: $viewModel.displayName)
                                .textFieldStyle(.roundedBorder)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Currency")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            HStack(spacing: 8) {
                                ForEach(CurrencyOption.allCases) { option in
                                    Button {
                                        viewModel.selectedCurrency = option
                                    } label: {
                                        VStack(spacing: 2) {
                                            Text(option.symbol)
                                                .font(.headline)
                                            Text(option.code)
                                                .font(.caption2)
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(
                                                    viewModel.selectedCurrency == option
                                                    ? FinTechTheme.accentColor(dynamicEnabled: viewModel.dynamicAccentEnabled).opacity(0.22)
                                                    : Color.secondary.opacity(0.1)
                                                )
                                        )
                                        .overlay {
                                            if viewModel.selectedCurrency == option {
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(FinTechTheme.accentColor(dynamicEnabled: viewModel.dynamicAccentEnabled), lineWidth: 1.5)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Appearance")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Picker("Theme", selection: $viewModel.selectedTheme) {
                                ForEach(AppThemeMode.allCases) { mode in
                                    Text(mode.localizedTitle).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        Toggle(isOn: $viewModel.dynamicAccentEnabled) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Dynamic Accent")
                                    .font(.subheadline.weight(.medium))
                                Text("Emerald-cyan telemetry glow")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Helpers

    private func previewStatPill(title: LocalizedStringKey, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold())
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(color.opacity(0.12)))
    }

    private func slideCaption(title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 8)
    }

    private var bottomControls: some View {
        HStack {
            if viewModel.currentPage > 0 {
                Button("Back") {
                    withAnimation(.snappy) {
                        viewModel.currentPage -= 1
                    }
                }
                .adaptiveGlassButton()
            }

            Spacer()

            if viewModel.currentPage < 3 {
                Button("Continue") {
                    withAnimation(.snappy) {
                        viewModel.currentPage += 1
                    }
                }
                .adaptiveGlassButton(prominent: true)
            } else {
                Button("Get Started") {
                    if let appState = container?.appState {
                        viewModel.completeOnboarding(appState: appState)
                    }
                }
                .adaptiveGlassButton(prominent: true)
            }
        }
    }
}
