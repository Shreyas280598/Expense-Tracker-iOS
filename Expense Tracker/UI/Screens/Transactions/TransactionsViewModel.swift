import Foundation
import Observation

struct TransactionDayGroup: Identifiable {
    let id: Date
    let date: Date
    let transactions: [Transaction]
}

@MainActor
@Observable
final class TransactionsViewModel {
    var transactions: [Transaction] = []
    var accounts: [Account] = []
    var splitGroups: [SplitGroup] = []

    var searchQuery: String = ""
    var selectedType: TransactionType?
    var selectedAccountId: UUID?
    var selectedCategory: ExpenseCategory?

    var undoDeletedTransaction: Transaction?
    var showUndoToast: Bool = false
    var errorMessage: String?

    private var undoTask: Task<Void, Never>?

    var accountsById: [UUID: Account] {
        Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
    }

    var filteredTransactions: [Transaction] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        return transactions.filter { tx in
            if let selectedType, tx.type != selectedType {
                return false
            }
            if let selectedAccountId,
               tx.accountId != selectedAccountId && tx.toAccountId != selectedAccountId {
                return false
            }
            if let selectedCategory, tx.category != selectedCategory {
                return false
            }
            if !query.isEmpty {
                let inTitle = tx.title.lowercased().contains(query)
                let inMerchant = tx.merchant.lowercased().contains(query)
                let inNotes = tx.notes.lowercased().contains(query)
                let inTags = tx.tags.contains { $0.lowercased().contains(query) }
                if !inTitle && !inMerchant && !inNotes && !inTags {
                    return false
                }
            }
            return true
        }
    }

    var groupedTransactions: [TransactionDayGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredTransactions) { tx in
            calendar.startOfDay(for: tx.date)
        }
        return grouped.keys
            .sorted(by: >)
            .map { day in
                let dayTxs = (grouped[day] ?? []).sorted { $0.date > $1.date }
                return TransactionDayGroup(id: day, date: day, transactions: dayTxs)
            }
    }

    var hasActiveFilters: Bool {
        selectedType != nil || selectedAccountId != nil || selectedCategory != nil || !searchQuery.isEmpty
    }

    func clearFilters() {
        searchQuery = ""
        selectedType = nil
        selectedAccountId = nil
        selectedCategory = nil
    }

    func load(using container: any AppContainerProtocol) async {
        do {
            async let loadedTxs = container.expenseRepository.fetchTransactions()
            async let loadedAccounts = container.expenseRepository.fetchAccounts()
            async let loadedGroups = container.splitwiseRepository.fetchGroups()

            self.transactions = try await loadedTxs
            self.accounts = try await loadedAccounts
            self.splitGroups = try await loadedGroups
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteTransaction(_ transaction: Transaction, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.deleteTransaction(id: transaction.id)
            undoDeletedTransaction = transaction
            showUndoToast = true
            container.appState.notifyDataChanged()
            await load(using: container)

            undoTask?.cancel()
            undoTask = Task {
                try? await Task.sleep(for: .seconds(4.5))
                if !Task.isCancelled {
                    self.showUndoToast = false
                    self.undoDeletedTransaction = nil
                }
            }
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func undoDelete(using container: any AppContainerProtocol) async {
        guard let restored = undoDeletedTransaction else { return }
        undoTask?.cancel()
        showUndoToast = false
        undoDeletedTransaction = nil

        do {
            try await container.expenseRepository.addTransaction(
                restored,
                defaultCurrencyCode: container.appState.preferences.currencyCode
            )
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
