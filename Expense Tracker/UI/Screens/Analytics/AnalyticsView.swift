import SwiftUI

struct AnalyticsView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel = AnalyticsViewModel()

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var dynamicAccent: Bool {
        container?.appState.preferences.dynamicAccentEnabled ?? true
    }

    var body: some View {
        NavigationStack {
            ZStack {
                FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

                ScrollView {
                    VStack(spacing: 16) {
                        Picker("Period", selection: $viewModel.selectedPeriod) {
                            ForEach(AnalyticsPeriod.allCases) { period in
                                Text(period.localizedTitle).tag(period)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: viewModel.selectedPeriod) { _, _ in
                            if let container {
                                viewModel.recompute(using: container)
                            }
                        }

                        telemetryGrid

                        GlassBentoCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Category Breakdown")
                                    .font(.headline)

                                InteractiveDonutChart(
                                    items: viewModel.insights.categoryBreakdown,
                                    totalAmount: viewModel.insights.periodExpense,
                                    currencySymbol: currencySymbol,
                                    selectedCategory: $viewModel.selectedCategory
                                )
                            }
                        }

                        GlassBentoCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("7-Day Spend Velocity")
                                    .font(.headline)
                                SpendPulseChart(
                                    points: viewModel.insights.sevenDayPulse,
                                    currencySymbol: currencySymbol,
                                    accentColor: FinTechTheme.accentColor(dynamicEnabled: dynamicAccent),
                                    height: 160
                                )
                            }
                        }

                        paymentBreakdownCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let csvUrl = viewModel.exportedCsvUrl {
                        ShareLink(item: csvUrl, preview: SharePreview("Transactions CSV")) {
                            Label("Export CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .task(id: container?.appState.dataVersion) {
                guard let container else { return }
                await viewModel.load(using: container)
            }
        }
    }

    private var telemetryGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            metricCard(
                title: "Net Cash Flow",
                value: AppFormatters.currency(viewModel.insights.netCashFlow, symbol: currencySymbol, showSign: true),
                systemImage: "waveform.path.ecg",
                color: viewModel.insights.netCashFlow >= 0 ? FinTechTheme.emerald : FinTechTheme.rose
            )
            metricCard(
                title: "Savings Rate",
                value: AppFormatters.percent(viewModel.insights.savingsRatePercent),
                systemImage: "sparkles",
                color: FinTechTheme.cyan
            )
            metricCard(
                title: "Daily Burn Rate",
                value: AppFormatters.currency(viewModel.insights.dailyBurnRate, symbol: currencySymbol),
                systemImage: "flame.fill",
                color: FinTechTheme.amber
            )
            metricCard(
                title: "Projected Spend",
                value: AppFormatters.currency(viewModel.insights.projectedMonthlySpend, symbol: currencySymbol),
                systemImage: "chart.line.uptrend.xyaxis",
                color: FinTechTheme.indigo
            )
        }
    }

    private func metricCard(title: LocalizedStringKey, value: String, systemImage: String, color: Color) -> some View {
        GlassBentoCard(cornerRadius: 20, tint: color.opacity(0.06), padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: systemImage)
                        .font(.caption.bold())
                        .foregroundStyle(color)
                    Spacer()
                }
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline.bold())
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
    }

    private var paymentBreakdownCard: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Payment Breakdown")
                    .font(.headline)

                if viewModel.insights.paymentBreakdown.isEmpty {
                    Text("No expense payment methods recorded in this period.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.insights.paymentBreakdown) { item in
                        VStack(spacing: 6) {
                            HStack {
                                Text(item.method)
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text(AppFormatters.currency(item.amount, symbol: currencySymbol))
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                                Text("(\(AppFormatters.percent(item.percentage)))")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            ProgressView(value: min(max(item.percentage / 100.0, 0), 1))
                                .tint(FinTechTheme.accentColor(dynamicEnabled: dynamicAccent))
                        }
                    }
                }
            }
        }
    }
}
