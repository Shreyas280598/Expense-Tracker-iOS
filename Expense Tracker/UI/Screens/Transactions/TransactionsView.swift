import SwiftUI

struct TransactionsView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel = TransactionsViewModel()
    @State private var showAddSheet = false
    @State private var editingTransaction: Transaction?

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var dynamicAccent: Bool {
        container?.appState.preferences.dynamicAccentEnabled ?? true
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

                VStack(spacing: 0) {
                    filterBar
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)

                    if viewModel.groupedTransactions.isEmpty {
                        ContentUnavailableView {
                            Label(
                                viewModel.hasActiveFilters ? "No Matching Activity" : "No Transactions Yet",
                                systemImage: viewModel.hasActiveFilters ? "line.3.horizontal.decrease.circle" : "tray"
                            )
                        } description: {
                            Text(
                                viewModel.hasActiveFilters
                                ? "Try clearing your search or filters."
                                : "Tap + to log your first expense, income, or transfer."
                            )
                        } actions: {
                            if viewModel.hasActiveFilters {
                                Button("Clear Filters") {
                                    viewModel.clearFilters()
                                }
                                .adaptiveGlassButton()
                            } else {
                                Button("Add Transaction") {
                                    showAddSheet = true
                                }
                                .adaptiveGlassButton(prominent: true)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        List {
                            ForEach(viewModel.groupedTransactions) { group in
                                Section {
                                    ForEach(group.transactions) { tx in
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
                                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                guard let container else { return }
                                                Task {
                                                    await viewModel.deleteTransaction(tx, using: container)
                                                }
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                    }
                                } header: {
                                    Text(AppFormatters.relativeDayHeader(group.date))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .scrollContentBackground(.hidden)
                    }
                }

                if viewModel.showUndoToast {
                    undoToast
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .navigationTitle("Activity")
            .searchable(text: $viewModel.searchQuery, prompt: "Search title, merchant, tags, notes")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddEditTransactionSheet(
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
            .task(id: container?.appState.dataVersion) {
                reload()
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Button("All Types") { viewModel.selectedType = nil }
                    ForEach(TransactionType.allCases) { txType in
                        Button(txType.localizedTitle) {
                            viewModel.selectedType = txType
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.selectedType?.localizedTitle ?? "Type",
                        isActive: viewModel.selectedType != nil,
                        systemImage: "arrow.up.arrow.down"
                    )
                }

                Menu {
                    Button("All Accounts") { viewModel.selectedAccountId = nil }
                    ForEach(viewModel.accounts) { account in
                        Button(account.name) {
                            viewModel.selectedAccountId = account.id
                        }
                    }
                } label: {
                    let accTitle: LocalizedStringKey = viewModel.selectedAccountId
                        .flatMap { viewModel.accountsById[$0]?.name }
                        .map { LocalizedStringKey($0) } ?? "Account"
                    filterChip(
                        title: accTitle,
                        isActive: viewModel.selectedAccountId != nil,
                        systemImage: "wallet.bifold"
                    )
                }

                Menu {
                    Button("All Categories") { viewModel.selectedCategory = nil }
                    ForEach(ExpenseCategory.allCases) { cat in
                        Button(cat.localizedTitle) {
                            viewModel.selectedCategory = cat
                        }
                    }
                } label: {
                    filterChip(
                        title: viewModel.selectedCategory?.localizedTitle ?? "Category",
                        isActive: viewModel.selectedCategory != nil,
                        systemImage: "tag"
                    )
                }

                if viewModel.hasActiveFilters {
                    Button {
                        viewModel.clearFilters()
                    } label: {
                        Label("Reset", systemImage: "xmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                    }
                    .adaptiveGlass(in: Capsule(), tint: FinTechTheme.rose.opacity(0.18), interactive: true)
                }
            }
        }
    }

    private func filterChip(title: LocalizedStringKey, isActive: Bool, systemImage: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: systemImage)
                .font(.caption2)
            Text(title)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(isActive ? FinTechTheme.accentColor(dynamicEnabled: dynamicAccent) : .primary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .adaptiveGlass(
            in: Capsule(),
            tint: isActive ? FinTechTheme.accentColor(dynamicEnabled: dynamicAccent).opacity(0.2) : nil,
            interactive: true
        )
    }

    private var undoToast: some View {
        HStack {
            Image(systemName: "trash.circle.fill")
                .foregroundStyle(FinTechTheme.rose)
            Text("Transaction deleted")
                .font(.subheadline.weight(.medium))
            Spacer()
            Button("Undo") {
                guard let container else { return }
                Task {
                    await viewModel.undoDelete(using: container)
                }
            }
            .font(.subheadline.bold())
            .foregroundStyle(FinTechTheme.accentColor(dynamicEnabled: dynamicAccent))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .adaptiveGlass(in: Capsule(), interactive: true)
    }

    private func reload() {
        guard let container else { return }
        Task {
            await viewModel.load(using: container)
        }
    }
}
