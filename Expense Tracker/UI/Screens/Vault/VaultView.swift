import SwiftUI

struct VaultView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel = VaultViewModel()

    @State private var showAddBudget = false
    @State private var showAddGoal = false
    @State private var showAddSubscription = false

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
                        budgetsSection
                        goalsSection
                        subscriptionsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Vault")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showAddBudget = true
                        } label: {
                            Label("New Budget", systemImage: "gauge.with.dots.needle.67percent")
                        }
                        Button {
                            showAddGoal = true
                        } label: {
                            Label("New Savings Goal", systemImage: "target")
                        }
                        Button {
                            showAddSubscription = true
                        } label: {
                            Label("New Subscription", systemImage: "repeat.circle")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddBudget) {
                AddBudgetSheet { category, limit, threshold in
                    guard let container else { return }
                    Task {
                        await viewModel.saveBudget(
                            category: category,
                            limit: limit,
                            threshold: threshold,
                            using: container
                        )
                    }
                }
            }
            .sheet(isPresented: $showAddGoal) {
                AddGoalSheet(currencySymbol: currencySymbol) { title, target, current, date, icon in
                    guard let container else { return }
                    Task {
                        await viewModel.saveGoal(
                            title: title,
                            targetAmount: target,
                            currentAmount: current,
                            targetDate: date,
                            iconName: icon,
                            using: container
                        )
                    }
                }
            }
            .sheet(isPresented: $showAddSubscription) {
                AddSubscriptionSheet(accounts: viewModel.accounts, currencySymbol: currencySymbol) { name, amount, category, cycle, nextDate, accountId in
                    guard let container else { return }
                    Task {
                        await viewModel.saveSubscription(
                            name: name,
                            amount: amount,
                            category: category,
                            cycle: cycle,
                            nextBillingDate: nextDate,
                            accountId: accountId,
                            using: container
                        )
                    }
                }
            }
            .task(id: container?.appState.dataVersion) {
                guard let container else { return }
                await viewModel.load(using: container)
            }
        }
    }

    // MARK: - Budgets

    private var budgetsSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Monthly Budgets", systemImage: "gauge.with.dots.needle.67percent")
                        .font(.headline)
                    Spacer()
                    Button("Add") {
                        showAddBudget = true
                    }
                    .font(.caption.bold())
                }

                if viewModel.budgets.isEmpty {
                    Text("No category budgets set. Add a monthly limit to get threshold alerts.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.budgets) { alert in
                        let progress = min(max(alert.utilizationPercent / 100.0, 0), 1)
                        let barColor: Color = alert.isOverBudget
                            ? FinTechTheme.rose
                            : (alert.isAlertTriggered ? FinTechTheme.amber : FinTechTheme.emerald)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label(alert.budget.category.localizedTitle, systemImage: alert.budget.category.systemImage)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                if alert.isAlertTriggered {
                                    Text(alert.isOverBudget ? "Over Limit" : "Alert")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Capsule().fill(barColor.opacity(0.18)))
                                        .foregroundStyle(barColor)
                                }
                                Text("\(AppFormatters.currency(alert.spent, symbol: currencySymbol)) / \(AppFormatters.currency(alert.budget.monthlyLimit, symbol: currencySymbol))")
                                    .font(.caption.bold())
                                    .monospacedDigit()
                            }

                            ProgressView(value: progress)
                                .tint(barColor)
                        }
                        .padding(.vertical, 4)
                        .contextMenu {
                            Button(role: .destructive) {
                                guard let container else { return }
                                Task {
                                    await viewModel.deleteBudget(id: alert.budget.id, using: container)
                                }
                            } label: {
                                Label("Delete Budget", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Savings Goals

    private var goalsSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Savings Goals", systemImage: "target")
                        .font(.headline)
                    Spacer()
                    Button("Add") {
                        showAddGoal = true
                    }
                    .font(.caption.bold())
                }

                if viewModel.goals.isEmpty {
                    Text("No savings goals yet. Set a target date and boost it anytime.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.goals) { goal in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label(goal.title, systemImage: goal.iconName)
                                    .font(.subheadline.weight(.semibold))
                                Spacer()
                                Button("+100") {
                                    guard let container else { return }
                                    Task {
                                        await viewModel.boostGoal(id: goal.id, amount: 100, using: container)
                                    }
                                }
                                .font(.caption.bold())
                                .adaptiveGlassButton(prominent: true)
                            }

                            ProgressView(value: goal.progress)
                                .tint(FinTechTheme.cyan)

                            HStack {
                                Text("\(AppFormatters.currency(goal.currentAmount, symbol: currencySymbol)) of \(AppFormatters.currency(goal.targetAmount, symbol: currencySymbol))")
                                    .font(.caption)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                Spacer()
                                Text("Target \(AppFormatters.shortDate(goal.targetDate))")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.vertical, 4)
                        .contextMenu {
                            Button(role: .destructive) {
                                guard let container else { return }
                                Task {
                                    await viewModel.deleteGoal(id: goal.id, using: container)
                                }
                            } label: {
                                Label("Delete Goal", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Subscriptions

    private var subscriptionsSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Subscriptions", systemImage: "repeat.circle.fill")
                        .font(.headline)
                    Spacer()
                    Button("Add") {
                        showAddSubscription = true
                    }
                    .font(.caption.bold())
                }

                if viewModel.subscriptions.isEmpty {
                    Text("No subscriptions tracked yet. Add recurring bills to pay & log in 1 tap.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.subscriptions) { sub in
                        VStack(spacing: 8) {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(sub.name)
                                        .font(.subheadline.weight(.semibold))
                                    HStack(spacing: 4) {
                                        Text(AppFormatters.currency(sub.amount, symbol: currencySymbol))
                                            .monospacedDigit()
                                        Text("·")
                                        Text(sub.billingCycle.localizedTitle)
                                        Text("·")
                                        Text(AppFormatters.shortDate(sub.nextBillingDate))
                                    }
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                }
                                Spacer()

                                Toggle("", isOn: Binding(
                                    get: { sub.isActive },
                                    set: { newValue in
                                        guard let container else { return }
                                        Task {
                                            await viewModel.toggleSubscription(id: sub.id, isActive: newValue, using: container)
                                        }
                                    }
                                ))
                                .labelsHidden()
                            }

                            if sub.isActive {
                                HStack {
                                    Spacer()
                                    Button("Pay & Log Now") {
                                        guard let container else { return }
                                        Task {
                                            await viewModel.paySubscriptionNow(id: sub.id, using: container)
                                        }
                                    }
                                    .font(.caption.bold())
                                    .adaptiveGlassButton()
                                }
                            }
                        }
                        .padding(.vertical, 4)
                        .contextMenu {
                            Button(role: .destructive) {
                                guard let container else { return }
                                Task {
                                    await viewModel.deleteSubscription(id: sub.id, using: container)
                                }
                            } label: {
                                Label("Delete Subscription", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Vault Creation Sheets

struct AddBudgetSheet: View {
    @Environment(\.dismiss) private var dismiss
    let onSave: (ExpenseCategory, Double, Int) -> Void

    @State private var category: ExpenseCategory = .food
    @State private var limitText: String = ""
    @State private var threshold: Int = 80

    var body: some View {
        NavigationStack {
            Form {
                Picker("Category", selection: $category) {
                    ForEach(ExpenseCategory.expenseCategories) { cat in
                        Label(cat.localizedTitle, systemImage: cat.systemImage).tag(cat)
                    }
                }
                TextField("Monthly Limit", text: $limitText)
                    .keyboardType(.decimalPad)
                Stepper("Alert at \(threshold)%", value: $threshold, in: 50...100, step: 5)
            }
            .navigationTitle("New Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let val = Double(limitText.replacingOccurrences(of: ",", with: ".")), val > 0 {
                            onSave(category, val, threshold)
                            dismiss()
                        }
                    }
                    .disabled((Double(limitText.replacingOccurrences(of: ",", with: ".")) ?? 0) <= 0)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct AddGoalSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currencySymbol: String
    let onSave: (String, Double, Double, Date, String) -> Void

    @State private var title: String = ""
    @State private var targetText: String = ""
    @State private var currentText: String = "0"
    @State private var targetDate: Date = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date()
    @State private var iconName: String = "target"

    private let icons = ["target", "airplane", "laptopcomputer", "house.fill", "shield.checkered", "car.fill"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Goal Title", text: $title)
                HStack {
                    Text(currencySymbol)
                    TextField("Target Amount", text: $targetText)
                        .keyboardType(.decimalPad)
                }
                HStack {
                    Text(currencySymbol)
                    TextField("Starting Saved Amount", text: $currentText)
                        .keyboardType(.decimalPad)
                }
                DatePicker("Target Date", selection: $targetDate, displayedComponents: .date)
                Picker("Icon", selection: $iconName) {
                    ForEach(icons, id: \.self) { icon in
                        Image(systemName: icon).tag(icon)
                    }
                }
                .pickerStyle(.segmented)
            }
            .navigationTitle("New Savings Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let target = Double(targetText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        let current = Double(currentText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        if !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && target > 0 {
                            onSave(title.trimmingCharacters(in: .whitespacesAndNewlines), target, max(0, current), targetDate, iconName)
                            dismiss()
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Double(targetText.replacingOccurrences(of: ",", with: ".")) ?? 0) <= 0)
                }
            }
        }
    }
}

struct AddSubscriptionSheet: View {
    @Environment(\.dismiss) private var dismiss
    let accounts: [Account]
    let currencySymbol: String
    let onSave: (String, Double, ExpenseCategory, BillingCycle, Date, UUID?) -> Void

    @State private var name: String = ""
    @State private var amountText: String = ""
    @State private var category: ExpenseCategory = .subscriptions
    @State private var cycle: BillingCycle = .monthly
    @State private var nextDate: Date = Date()
    @State private var accountId: UUID?

    var body: some View {
        NavigationStack {
            Form {
                TextField("Subscription Name", text: $name)
                HStack {
                    Text(currencySymbol)
                    TextField("Amount", text: $amountText)
                        .keyboardType(.decimalPad)
                }
                Picker("Category", selection: $category) {
                    ForEach(ExpenseCategory.expenseCategories) { cat in
                        Label(cat.localizedTitle, systemImage: cat.systemImage).tag(cat)
                    }
                }
                Picker("Billing Cycle", selection: $cycle) {
                    ForEach(BillingCycle.allCases) { item in
                        Text(item.localizedTitle).tag(item)
                    }
                }
                DatePicker("Next Billing Date", selection: $nextDate, displayedComponents: .date)
                if !accounts.isEmpty {
                    Picker("Account", selection: $accountId) {
                        Text("Default Wallet").tag(UUID?.none)
                        ForEach(accounts) { account in
                            Text(account.name).tag(UUID?.some(account.id))
                        }
                    }
                }
            }
            .navigationTitle("New Subscription")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let amount = Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
                        if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && amount > 0 {
                            onSave(name.trimmingCharacters(in: .whitespacesAndNewlines), amount, category, cycle, nextDate, accountId)
                            dismiss()
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0) <= 0)
                }
            }
        }
    }
}
