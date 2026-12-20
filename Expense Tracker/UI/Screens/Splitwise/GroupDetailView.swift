import SwiftUI

struct GroupDetailView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: GroupDetailViewModel
    @State private var showAddExpense = false
    @State private var showAddMember = false
    @State private var newMemberName = ""
    @State private var settlementToConfirm: SettlementTransfer?
    @State private var syncSettlementToAccount = true
    @State private var selectedSyncAccountId: UUID?

    init(group: SplitGroup) {
        _viewModel = State(initialValue: GroupDetailViewModel(group: group))
    }

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var dynamicAccent: Bool {
        container?.appState.preferences.dynamicAccentEnabled ?? true
    }

    var body: some View {
        ZStack {
            FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

            ScrollView {
                VStack(spacing: 16) {
                    settlementsSection
                    membersSection
                    expensesSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .navigationTitle(viewModel.group.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showAddExpense = true
                    } label: {
                        Label("Add Group Expense", systemImage: "plus.circle")
                    }

                    Button {
                        showAddMember = true
                    } label: {
                        Label("Add Member", systemImage: "person.badge.plus")
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showAddExpense) {
            AddSplitExpenseSheet(group: viewModel.group) { title, amount, payerId, mode, shares, notes in
                guard let container else { return }
                Task {
                    await viewModel.addExpense(
                        title: title,
                        amount: amount,
                        paidByMemberId: payerId,
                        mode: mode,
                        shares: shares,
                        notes: notes,
                        using: container
                    )
                }
            }
        }
        .sheet(item: $settlementToConfirm) { transfer in
            settleUpSheet(for: transfer)
        }
        .alert("Add Member", isPresented: $showAddMember) {
            TextField("Member Name", text: $newMemberName)
            Button("Cancel", role: .cancel) { newMemberName = "" }
            Button("Add") {
                guard let container else { return }
                let name = newMemberName
                newMemberName = ""
                Task {
                    await viewModel.addMember(name: name, using: container)
                }
            }
        }
        .task(id: container?.appState.dataVersion) {
            guard let container else { return }
            await viewModel.refresh(using: container)
            selectedSyncAccountId = viewModel.accounts.first?.id
        }
    }

    private var settlementsSection: some View {
        GlassBentoCard(tint: FinTechTheme.emerald.opacity(0.06)) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Suggested Settlements", systemImage: "arrow.left.arrow.right.circle.fill")
                        .font(.headline)
                    Spacer()
                    if !viewModel.settlements.isEmpty {
                        Text("\(viewModel.settlements.count) transfers")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                if viewModel.settlements.isEmpty {
                    Text("Everyone is settled up in this group.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.settlements) { transfer in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(transfer.fromMemberName) → \(transfer.toMemberName)")
                                    .font(.subheadline.weight(.semibold))
                                Text(AppFormatters.currency(transfer.amount, symbol: currencySymbol))
                                    .font(.subheadline.bold())
                                    .monospacedDigit()
                                    .foregroundStyle(FinTechTheme.emerald)
                            }
                            Spacer()
                            Button("Settle Up") {
                                selectedSyncAccountId = viewModel.accounts.first?.id
                                settlementToConfirm = transfer
                            }
                            .font(.caption.bold())
                            .adaptiveGlassButton(prominent: true)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private var membersSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Member Balances", systemImage: "person.2.fill")
                        .font(.headline)
                    Spacer()
                    Button {
                        showAddMember = true
                    } label: {
                        Label("Add", systemImage: "person.badge.plus")
                            .font(.caption.bold())
                    }
                }

                ForEach(viewModel.memberBalances) { balance in
                    HStack {
                        Circle()
                            .fill(FinTechTheme.indigo.opacity(0.2))
                            .frame(width: 32, height: 32)
                            .overlay {
                                Text(String(balance.memberName.prefix(1)).uppercased())
                                    .font(.caption.bold())
                                    .foregroundStyle(FinTechTheme.indigo)
                            }

                        Text(balance.memberName)
                            .font(.subheadline.weight(.medium))

                        if balance.isCurrentUser {
                            Text("You")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(FinTechTheme.emerald.opacity(0.18)))
                                .foregroundStyle(FinTechTheme.emerald)
                        }

                        Spacer()

                        let net = balance.netAmount
                        Text(
                            abs(net) < 0.01
                            ? "Settled"
                            : AppFormatters.currency(net, symbol: currencySymbol, showSign: true)
                        )
                        .font(.subheadline.bold())
                        .monospacedDigit()
                        .foregroundStyle(
                            abs(net) < 0.01 ? .secondary : (net > 0 ? FinTechTheme.emerald : FinTechTheme.rose)
                        )

                        if !balance.isCurrentUser && viewModel.group.expenses.isEmpty {
                            Button(role: .destructive) {
                                guard let container else { return }
                                Task {
                                    await viewModel.removeMember(memberId: balance.id, using: container)
                                }
                            } label: {
                                Image(systemName: "xmark.circle")
                                    .foregroundStyle(.tertiary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var expensesSection: some View {
        GlassBentoCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Group Bills", systemImage: "doc.text.fill")
                        .font(.headline)
                    Spacer()
                    Button("Add Bill") {
                        showAddExpense = true
                    }
                    .font(.caption.bold())
                }

                if viewModel.group.expenses.isEmpty {
                    Text("No bills recorded yet. Add a bill to split across members.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(viewModel.group.expenses) { expense in
                        let payerName = viewModel.group.members.first(where: { $0.id == expense.paidByMemberId })?.name ?? "Member"
                        HStack {
                            Image(systemName: expense.isSettlement ? "checkmark.seal.fill" : expense.splitMode.systemImage)
                                .foregroundStyle(expense.isSettlement ? FinTechTheme.emerald : FinTechTheme.indigo)
                                .frame(width: 28)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(expense.title)
                                    .font(.subheadline.weight(.semibold))
                                Text("Paid by \(payerName) · \(AppFormatters.shortDate(expense.date))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(AppFormatters.currency(expense.amount, symbol: currencySymbol))
                                .font(.subheadline.bold())
                                .monospacedDigit()
                        }
                        .padding(.vertical, 4)
                        .contextMenu {
                            Button(role: .destructive) {
                                guard let container else { return }
                                Task {
                                    await viewModel.deleteExpense(id: expense.id, using: container)
                                }
                            } label: {
                                Label("Delete Bill", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    private func settleUpSheet(for transfer: SettlementTransfer) -> some View {
        NavigationStack {
            Form {
                Section("Settlement") {
                    LabeledContent("From", value: transfer.fromMemberName)
                    LabeledContent("To", value: transfer.toMemberName)
                    LabeledContent("Amount", value: AppFormatters.currency(transfer.amount, symbol: currencySymbol))
                }

                Section("Personal Ledger Sync") {
                    Toggle("Sync to Personal Account", isOn: $syncSettlementToAccount)

                    if syncSettlementToAccount {
                        if viewModel.accounts.isEmpty {
                            Text("Main Wallet will be created automatically.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Picker("Account", selection: $selectedSyncAccountId) {
                                ForEach(viewModel.accounts) { account in
                                    Text(account.name).tag(UUID?.some(account.id))
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Confirm Settlement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { settlementToConfirm = nil }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") {
                        guard let container else { return }
                        Task {
                            await viewModel.settleUp(
                                transfer: transfer,
                                syncToPersonalAccount: syncSettlementToAccount,
                                selectedAccountId: selectedSyncAccountId,
                                using: container
                            )
                            settlementToConfirm = nil
                        }
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct AddSplitExpenseSheet: View {
    @Environment(\.appContainer) private var container
    @Environment(\.dismiss) private var dismiss

    let group: SplitGroup
    let onSave: (String, Double, UUID, SplitMode, [SplitShare], String) -> Void

    @State private var title: String = ""
    @State private var amountText: String = ""
    @State private var paidByMemberId: UUID
    @State private var splitMode: SplitMode = .equally
    @State private var selectedMemberIds: Set<UUID>
    @State private var memberInputStrings: [UUID: String] = [:]
    @State private var notes: String = ""

    init(
        group: SplitGroup,
        onSave: @escaping (String, Double, UUID, SplitMode, [SplitShare], String) -> Void
    ) {
        self.group = group
        self.onSave = onSave
        let defaultPayer = group.members.first(where: \.isCurrentUser)?.id ?? group.members.first?.id ?? UUID()
        _paidByMemberId = State(initialValue: defaultPayer)
        _selectedMemberIds = State(initialValue: Set(group.members.map(\.id)))
    }

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var parsedAmount: Double {
        Double(amountText.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private var activeMembers: [SplitMember] {
        group.members.filter { selectedMemberIds.contains($0.id) }
    }

    private var numericInputs: [UUID: Double] {
        var result: [UUID: Double] = [:]
        for member in activeMembers {
            let raw = memberInputStrings[member.id] ?? ""
            let val = Double(raw.replacingOccurrences(of: ",", with: ".")) ?? (splitMode == .shares ? 1 : 0)
            result[member.id] = val
        }
        return result
    }

    private var liveValidationResult: Result<[SplitShare], SplitCalculationError> {
        let calculator = container?.calculateSplitShares ?? CalculateSplitSharesUseCase()
        do {
            let shares = try calculator.calculate(
                totalAmount: parsedAmount,
                mode: splitMode,
                memberIds: activeMembers.map(\.id),
                inputs: numericInputs
            )
            return .success(shares)
        } catch let error as SplitCalculationError {
            return .failure(error)
        } catch {
            return .failure(.invalidTotalAmount)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Bill Details") {
                    TextField("Title (e.g., Dinner, Hotel)", text: $title)
                    HStack {
                        Text(currencySymbol)
                            .foregroundStyle(.secondary)
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .font(.title3.bold())
                            .monospacedDigit()
                    }
                    Picker("Paid By", selection: $paidByMemberId) {
                        ForEach(group.members) { member in
                            Text(member.name).tag(member.id)
                        }
                    }
                    TextField("Notes (optional)", text: $notes)
                }

                Section("Split Mode") {
                    Picker("Mode", selection: $splitMode) {
                        ForEach(SplitMode.allCases) { mode in
                            Text(mode.localizedTitle).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Participants & Shares") {
                    ForEach(group.members) { member in
                        let isSelected = selectedMemberIds.contains(member.id)
                        HStack {
                            Button {
                                if isSelected {
                                    selectedMemberIds.remove(member.id)
                                } else {
                                    selectedMemberIds.insert(member.id)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(isSelected ? FinTechTheme.emerald : .secondary)
                                    Text(member.name)
                                        .foregroundStyle(.primary)
                                }
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            if isSelected {
                                if splitMode == .equally {
                                    if case .success(let shares) = liveValidationResult,
                                       let share = shares.first(where: { $0.memberId == member.id }) {
                                        Text(AppFormatters.currency(share.amount, symbol: currencySymbol))
                                            .font(.subheadline.bold())
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                } else {
                                    TextField(placeholderForMode, text: binding(for: member.id))
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 90)
                                        .textFieldStyle(.roundedBorder)
                                        .monospacedDigit()
                                }
                            }
                        }
                    }
                }

                Section("Live Validation") {
                    switch liveValidationResult {
                    case .success(let shares):
                        HStack {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(FinTechTheme.emerald)
                            Text("Split balanced (\(shares.count) shares)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(FinTechTheme.emerald)
                        }
                    case .failure(let error):
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(FinTechTheme.amber)
                            Text(error.localizedDescriptionKey)
                                .font(.subheadline)
                                .foregroundStyle(FinTechTheme.amber)
                        }
                    }
                }
            }
            .navigationTitle("Add Group Bill")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if case .success(let shares) = liveValidationResult {
                            onSave(
                                title.trimmingCharacters(in: .whitespacesAndNewlines),
                                parsedAmount,
                                paidByMemberId,
                                splitMode,
                                shares,
                                notes
                            )
                            dismiss()
                        }
                    }
                    .disabled(!canSave)
                }
            }
        }
    }

    private var canSave: Bool {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        if case .success = liveValidationResult {
            return true
        }
        return false
    }

    private var placeholderForMode: String {
        switch splitMode {
        case .equally: return ""
        case .exact: return "0.00"
        case .percent: return "%"
        case .shares: return "1"
        }
    }

    private func binding(for memberId: UUID) -> Binding<String> {
        Binding(
            get: { memberInputStrings[memberId] ?? (splitMode == .shares ? "1" : "") },
            set: { memberInputStrings[memberId] = $0 }
        )
    }
}
