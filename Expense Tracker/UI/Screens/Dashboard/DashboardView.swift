import SwiftUI

struct DashboardView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme

    let onSelectTab: (AppTab) -> Void

    @State private var viewModel = DashboardViewModel()
    @State private var quickAddType: TransactionType?
    @State private var editingTransaction: Transaction?
    @State private var showNewAccountSheet = false
    @State private var showSettingsSheet = false
    @State private var showQuickActionsExpanded = false

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var dynamicAccent: Bool {
        container?.appState.preferences.dynamicAccentEnabled ?? true
    }

    private var greetingText: String {
        let name = container?.appState.preferences.displayName ?? ""
        return name.isEmpty ? String(localized: "Welcome Back") : String(localized: "Hi, \(name)")
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

                ScrollView {
                    VStack(spacing: 16) {
                        heroBalanceCard
                            .padding(.horizontal, 16)

                        accountsCarousel

                        spendPulseSection
                            .padding(.horizontal, 16)

                        if !viewModel.insights.budgetAlerts.filter(\.isAlertTriggered).isEmpty {
                            budgetAlertsSection
                                .padding(.horizontal, 16)
                        }

                        if !viewModel.upcomingBills.isEmpty {
                            upcomingBillsSection
                                .padding(.horizontal, 16)
                        }

                        recentActivitySection
                            .padding(.horizontal, 16)
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 96)
                }

                floatingQuickActionDock
                    .padding(.trailing, 18)
                    .padding(.bottom, 18)
            }
            .navigationTitle(greetingText)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                }
            }
            .sheet(item: $quickAddType) { txType in
                AddEditTransactionSheet(
                    initialType: txType,
                    accounts: viewModel.accounts,
                    splitGroups: viewModel.splitGroups
                ) {
                    reload()
                }
            }
            .sheet(item: $editingTransaction) { tx in
                AddEditTransactionSheet(
                    editingTransaction: tx,
                    accounts: viewModel.accounts,
                    splitGroups: viewModel.splitGroups
                ) {
                    reload()
                }
            }
            .sheet(isPresented: $showNewAccountSheet) {
                AddAccountSheet(currencySymbol: currencySymbol) { name, type, balance, colorHex in
                    guard let container else { return }
                    Task {
                        await viewModel.createAccount(
                            name: name,
                            type: type,
                            initialBalance: balance,
                            colorHex: colorHex,
                            using: container
                        )
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                if let prefs = container?.appState.preferences {
                    SettingsSheet(preferences: prefs)
                }
            }
            .task(id: container?.appState.dataVersion) {
                reload()
            }
        }
    }

    // MARK: - Hero Balance Card + Financial IQ

    private var heroBalanceCard: some View {
        GlassBentoCard(
            cornerRadius: 28,
            tint: dynamicAccent ? FinTechTheme.emerald.opacity(0.08) : nil,
            padding: 18
        ) {
            VStack(spacing: 16) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Net Balance")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text(AppFormatters.currency(viewModel.insights.netBalance, symbol: currencySymbol))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)

                        Text("Savings Rate: \(AppFormatters.percent(viewModel.insights.savingsRatePercent))")
                            .font(.caption.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    HealthScoreGauge(
                        score: viewModel.insights.healthScore,
                        size: 86,
                        dynamicAccent: dynamicAccent
                    )
                }

                AdaptiveGlassContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        glassSummaryPill(
                            title: "Income",
                            value: AppFormatters.currency(viewModel.insights.periodIncome, symbol: currencySymbol, compact: true),
                            systemImage: "arrow.down.left",
                            color: FinTechTheme.emerald
                        )
                        glassSummaryPill(
                            title: "Expense",
                            value: AppFormatters.currency(viewModel.insights.periodExpense, symbol: currencySymbol, compact: true),
                            systemImage: "arrow.up.right",
                            color: FinTechTheme.rose
                        )
                        glassSummaryPill(
                            title: "Split Net",
                            value: AppFormatters.currency(viewModel.splitSummary.netBalance, symbol: currencySymbol, showSign: true, compact: true),
                            systemImage: "person.2.fill",
                            color: FinTechTheme.indigo
                        )
                    }
                }
            }
        }
    }

    private func glassSummaryPill(
        title: LocalizedStringKey,
        value: String,
        systemImage: String,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.caption2.bold())
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.subheadline.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous), tint: color.opacity(0.1))
    }

    // MARK: - Accounts Carousel

    private var accountsCarousel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Accounts")
                    .font(.headline)
                Spacer()
                Button("+ New Account") {
                    showNewAccountSheet = true
                }
                .font(.caption.bold())
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.accounts) { account in
                        GlassBentoCard(cornerRadius: 20, tint: Color(hex: account.colorHex).opacity(0.08), padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: account.iconName)
                                        .foregroundStyle(Color(hex: account.colorHex))
                                    Spacer()
                                    Text(account.type.localizedTitle)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                Text(account.name)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                Text(AppFormatters.currency(account.balance, symbol: currencySymbol))
                                    .font(.headline.bold())
                                    .monospacedDigit()
                            }
                            .frame(width: 146)
                        }
                    }

                    Button {
                        showNewAccountSheet = true
                    } label: {
                        GlassBentoCard(cornerRadius: 20, padding: 14, interactive: true) {
                            VStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.title2)
                                    .foregroundStyle(FinTechTheme.accentColor(dynamicEnabled: dynamicAccent))
                                Text("Add Account")
                                    .font(.caption.bold())
                                    .foregroundStyle(.primary)
                            }
                            .frame(width: 120, height: 76)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            .scrollClipDisabled()
        }
    }

    // MARK: - 7-Day Spend Pulse

    private var spendPulseSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("7-Day Spend Pulse", systemImage: "waveform.path.ecg")
                        .font(.headline)
                    Spacer()
                    Button("Analytics") {
                        onSelectTab(.analytics)
                    }
                    .font(.caption.bold())
                }

                SpendPulseChart(
                    points: viewModel.insights.sevenDayPulse,
                    currencySymbol: currencySymbol,
                    accentColor: FinTechTheme.accentColor(dynamicEnabled: dynamicAccent),
                    height: 145
                )
            }
        }
    }

    // MARK: - Budget Alerts

    private var budgetAlertsSection: some View {
        GlassBentoCard(tint: FinTechTheme.amber.opacity(0.08)) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Budget Alerts", systemImage: "exclamationmark.triangle.fill")
                    .font(.headline)
                    .foregroundStyle(FinTechTheme.amber)

                ForEach(viewModel.insights.budgetAlerts.filter(\.isAlertTriggered)) { item in
                    HStack {
                        Label(item.budget.category.localizedTitle, systemImage: item.budget.category.systemImage)
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(AppFormatters.percent(item.utilizationPercent))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .foregroundStyle(item.isOverBudget ? FinTechTheme.rose : FinTechTheme.amber)
                    }
                }
            }
        }
    }

    // MARK: - Upcoming Bills

    private var upcomingBillsSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Upcoming Bills", systemImage: "calendar.badge.clock")
                        .font(.headline)
                    Spacer()
                    Button("Vault") {
                        onSelectTab(.vault)
                    }
                    .font(.caption.bold())
                }

                ForEach(viewModel.upcomingBills) { bill in
                    HStack {
                        Text(bill.name)
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(AppFormatters.shortDate(bill.nextBillingDate))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(AppFormatters.currency(bill.amount, symbol: currencySymbol))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                    }
                }
            }
        }
    }

    // MARK: - Recent Activity

    private var recentActivitySection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Recent Activity", systemImage: "clock.arrow.circlepath")
                        .font(.headline)
                    Spacer()
                    Button("See All") {
                        onSelectTab(.activity)
                    }
                    .font(.caption.bold())
                }

                if viewModel.recentTransactions.isEmpty {
                    Text("No recent activity. Tap + to record an expense, income, or transfer.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                } else {
                    ForEach(viewModel.recentTransactions) { tx in
                        Button {
                            editingTransaction = tx
                        } label: {
                            TransactionRowView(
                                transaction: tx,
                                accountName: viewModel.accountsById[tx.accountId]?.name ?? "Wallet",
                                currencySymbol: currencySymbol
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Floating Liquid Glass Quick Actions & + Button

    private var floatingQuickActionDock: some View {
        AdaptiveGlassContainer(spacing: 10) {
            VStack(alignment: .trailing, spacing: 10) {
                if showQuickActionsExpanded {
                    quickActionChip(title: "Expense", systemImage: "arrow.up.right", color: FinTechTheme.rose) {
                        showQuickActionsExpanded = false
                        quickAddType = .expense
                    }
                    quickActionChip(title: "Income", systemImage: "arrow.down.left", color: FinTechTheme.emerald) {
                        showQuickActionsExpanded = false
                        quickAddType = .income
                    }
                    quickActionChip(title: "Transfer", systemImage: "arrow.left.arrow.right", color: FinTechTheme.indigo) {
                        showQuickActionsExpanded = false
                        quickAddType = .transfer
                    }
                    quickActionChip(title: "Split Bill", systemImage: "person.2.fill", color: FinTechTheme.cyan) {
                        showQuickActionsExpanded = false
                        onSelectTab(.splitwise)
                    }
                }

                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        showQuickActionsExpanded.toggle()
                    }
                } label: {
                    Image(systemName: showQuickActionsExpanded ? "xmark" : "plus")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .adaptiveGlass(
                            in: Circle(),
                            tint: FinTechTheme.accentColor(dynamicEnabled: dynamicAccent).opacity(0.75),
                            interactive: true
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Quick Actions")
            }
        }
    }

    private func quickActionChip(
        title: LocalizedStringKey,
        systemImage: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.subheadline.bold())
                    .foregroundStyle(color)
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .adaptiveGlass(in: Capsule(), tint: color.opacity(0.14), interactive: true)
        }
        .buttonStyle(.plain)
        .transition(.scale(scale: 0.85, anchor: .bottomTrailing).combined(with: .opacity))
    }

    private func reload() {
        guard let container else { return }
        Task {
            await viewModel.load(using: container)
        }
    }
}

struct AddAccountSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currencySymbol: String
    let onCreate: (String, AccountType, Double, String) -> Void

    @State private var name: String = ""
    @State private var type: AccountType = .bank
    @State private var balanceText: String = "0"
    @State private var selectedColorHex: String = "#10B981"

    private let colorChoices = ["#10B981", "#06B6D4", "#6366F1", "#F59E0B", "#EC4899", "#8B5CF6"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Account Name (e.g., Main Wallet, Checking)", text: $name)

                Picker("Account Type", selection: $type) {
                    ForEach(AccountType.allCases) { item in
                        Label(item.localizedTitle, systemImage: item.defaultIcon).tag(item)
                    }
                }

                HStack {
                    Text(currencySymbol)
                    TextField("Initial Balance", text: $balanceText)
                        .keyboardType(.decimalPad)
                        .monospacedDigit()
                }

                HStack(spacing: 12) {
                    ForEach(colorChoices, id: \.self) { hex in
                        Circle()
                            .fill(Color(hex: hex))
                            .frame(width: 28, height: 28)
                            .overlay {
                                if selectedColorHex == hex {
                                    Circle().stroke(.primary, lineWidth: 2.5)
                                }
                            }
                            .onTapGesture {
                                selectedColorHex = hex
                            }
                    }
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("New Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let bal = Double(balanceText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        onCreate(name.trimmingCharacters(in: .whitespacesAndNewlines), type, bal, selectedColorHex)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
