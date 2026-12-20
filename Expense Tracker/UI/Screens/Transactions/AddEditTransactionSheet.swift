import SwiftUI

struct AddEditTransactionSheet: View {
    @Environment(\.appContainer) private var container
    @Environment(\.dismiss) private var dismiss

    let editingTransaction: Transaction?
    let initialType: TransactionType
    let accounts: [Account]
    let splitGroups: [SplitGroup]
    let onSaved: () -> Void

    @State private var type: TransactionType
    @State private var amountText: String
    @State private var title: String
    @State private var category: ExpenseCategory
    @State private var selectedAccountId: UUID
    @State private var destinationAccountId: UUID?
    @State private var date: Date
    @State private var merchant: String
    @State private var paymentMethod: PaymentMethod
    @State private var tagsText: String
    @State private var notes: String
    @State private var isRecurring: Bool
    @State private var recurrenceInterval: RecurrenceInterval
    @State private var splitWithGroup: Bool
    @State private var selectedSplitGroupId: UUID?
    @State private var validationError: LocalizedStringKey?
    @State private var isSaving: Bool = false

    init(
        editingTransaction: Transaction? = nil,
        initialType: TransactionType = .expense,
        accounts: [Account],
        splitGroups: [SplitGroup],
        onSaved: @escaping () -> Void
    ) {
        self.editingTransaction = editingTransaction
        self.initialType = initialType
        self.accounts = accounts
        self.splitGroups = splitGroups
        self.onSaved = onSaved

        let resolvedType = editingTransaction?.type ?? initialType
        let defaultAccountId = editingTransaction?.accountId ?? accounts.first?.id ?? UUID()

        _type = State(initialValue: resolvedType)
        _amountText = State(initialValue: editingTransaction.map { String(format: "%.2f", $0.amount) } ?? "")
        _title = State(initialValue: editingTransaction?.title ?? "")
        _category = State(initialValue: editingTransaction?.category ?? ExpenseCategory.categories(for: resolvedType).first ?? .food)
        _selectedAccountId = State(initialValue: defaultAccountId)
        _destinationAccountId = State(initialValue: editingTransaction?.toAccountId ?? accounts.dropFirst().first?.id)
        _date = State(initialValue: editingTransaction?.date ?? Date())
        _merchant = State(initialValue: editingTransaction?.merchant ?? "")
        _paymentMethod = State(initialValue: editingTransaction.flatMap { PaymentMethod(rawValue: $0.paymentMethod) } ?? .card)
        _tagsText = State(initialValue: editingTransaction?.tags.joined(separator: ", ") ?? "")
        _notes = State(initialValue: editingTransaction?.notes ?? "")
        _isRecurring = State(initialValue: editingTransaction?.isRecurring ?? false)
        _recurrenceInterval = State(initialValue: editingTransaction?.recurrenceInterval ?? .monthly)
        _splitWithGroup = State(initialValue: editingTransaction?.splitGroupId != nil)
        _selectedSplitGroupId = State(initialValue: editingTransaction?.splitGroupId ?? splitGroups.first?.id)
    }

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Transaction Type", selection: $type) {
                        ForEach(TransactionType.allCases) { txType in
                            Text(txType.localizedTitle).tag(txType)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: type) { _, newType in
                        let validCategories = ExpenseCategory.categories(for: newType)
                        if !validCategories.contains(category) {
                            category = validCategories.first ?? .other
                        }
                        if newType != .expense {
                            splitWithGroup = false
                        }
                    }

                    HStack(spacing: 8) {
                        Text(currencySymbol)
                            .font(.title2.bold())
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title.bold())
                            .monospacedDigit()
                    }

                    TextField("Title (e.g., Coffee, Salary)", text: $title)
                }

                Section("Account & Category") {
                    if accounts.isEmpty {
                        Label(
                            "Main Wallet will be created automatically with $0.00 starting balance.",
                            systemImage: "wallet.bifold.fill"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    } else {
                        Picker(type == .transfer ? "From Account" : "Account", selection: $selectedAccountId) {
                            ForEach(accounts) { account in
                                Text("\(account.name) (\(AppFormatters.currency(account.balance, symbol: currencySymbol)))")
                                    .tag(account.id)
                            }
                        }

                        if type == .transfer {
                            Picker("To Account", selection: $destinationAccountId) {
                                Text("Select destination").tag(UUID?.none)
                                ForEach(accounts.filter { $0.id != selectedAccountId }) { account in
                                    Text(account.name).tag(UUID?.some(account.id))
                                }
                            }
                        }
                    }

                    if type != .transfer {
                        Picker("Category", selection: $category) {
                            ForEach(ExpenseCategory.categories(for: type)) { cat in
                                Label(cat.localizedTitle, systemImage: cat.systemImage)
                                    .tag(cat)
                            }
                        }
                    }

                    DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }

                Section("Details") {
                    TextField("Merchant or Payee", text: $merchant)

                    Picker("Payment Method", selection: $paymentMethod) {
                        ForEach(PaymentMethod.allCases) { method in
                            Label(method.localizedTitle, systemImage: method.systemImage)
                                .tag(method)
                        }
                    }

                    TextField("Tags (comma separated)", text: $tagsText)
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Automation & Split") {
                    Toggle("Recurring Transaction", isOn: $isRecurring)

                    if isRecurring {
                        Picker("Frequency", selection: $recurrenceInterval) {
                            ForEach(RecurrenceInterval.allCases) { interval in
                                Text(interval.localizedTitle).tag(interval)
                            }
                        }
                    }

                    if type == .expense && !splitGroups.isEmpty && editingTransaction == nil {
                        Toggle("Split with Splitwise Group", isOn: $splitWithGroup)

                        if splitWithGroup {
                            Picker("Group", selection: $selectedSplitGroupId) {
                                ForEach(splitGroups) { group in
                                    Text(group.name).tag(UUID?.some(group.id))
                                }
                            }
                        }
                    }
                }

                if let validationError {
                    Section {
                        Text(validationError)
                            .font(.subheadline)
                            .foregroundStyle(FinTechTheme.rose)
                    }
                }
            }
            .navigationTitle(editingTransaction == nil ? LocalizedStringKey("Add Transaction") : LocalizedStringKey("Edit Transaction"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editingTransaction == nil ? LocalizedStringKey("Save") : LocalizedStringKey("Update")) {
                        Task { await save() }
                    }
                    .disabled(isSaving)
                }
            }
        }
    }

    private func save() async {
        guard let container else { return }
        let normalizedAmountText = amountText.replacingOccurrences(of: ",", with: ".")
        guard let amount = Double(normalizedAmountText), amount > 0 else {
            validationError = "Please enter an amount greater than zero."
            return
        }

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            validationError = "Please enter a title."
            return
        }

        if type == .transfer {
            if accounts.count < 2 {
                validationError = "Create at least two accounts to make a transfer."
                return
            }
            if destinationAccountId == nil || destinationAccountId == selectedAccountId {
                validationError = "Select a different destination account."
                return
            }
        }

        isSaving = true
        defer { isSaving = false }

        let tags = tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let resolvedCategory: ExpenseCategory = (type == .transfer) ? .transfer : category
        let splitGroupToLink = (type == .expense && splitWithGroup) ? selectedSplitGroupId : editingTransaction?.splitGroupId

        let tx = Transaction(
            id: editingTransaction?.id ?? UUID(),
            title: trimmedTitle,
            amount: amount,
            type: type,
            category: resolvedCategory,
            accountId: selectedAccountId,
            toAccountId: type == .transfer ? destinationAccountId : nil,
            date: date,
            merchant: merchant.trimmingCharacters(in: .whitespacesAndNewlines),
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            tags: tags,
            paymentMethod: paymentMethod.rawValue,
            isRecurring: isRecurring,
            recurrenceInterval: isRecurring ? recurrenceInterval : nil,
            splitGroupId: splitGroupToLink,
            createdAt: editingTransaction?.createdAt ?? Date()
        )

        do {
            if editingTransaction == nil {
                try await container.expenseRepository.addTransaction(
                    tx,
                    defaultCurrencyCode: container.appState.preferences.currencyCode
                )

                if let groupId = splitGroupToLink,
                   let group = splitGroups.first(where: { $0.id == groupId }),
                   !group.members.isEmpty {
                    let payerId = group.members.first(where: \.isCurrentUser)?.id ?? group.members[0].id
                    let shares = try container.calculateSplitShares.calculate(
                        totalAmount: amount,
                        mode: .equally,
                        memberIds: group.members.map(\.id)
                    )
                    let splitExpense = SplitExpense(
                        groupId: groupId,
                        title: trimmedTitle,
                        amount: amount,
                        paidByMemberId: payerId,
                        splitMode: .equally,
                        date: date,
                        notes: notes,
                        shares: shares
                    )
                    try await container.splitwiseRepository.addExpense(splitExpense, to: groupId)
                }
            } else {
                try await container.expenseRepository.updateTransaction(tx)
            }

            container.appState.notifyDataChanged()
            onSaved()
            dismiss()
        } catch {
            validationError = LocalizedStringKey(error.localizedDescription)
        }
    }
}
