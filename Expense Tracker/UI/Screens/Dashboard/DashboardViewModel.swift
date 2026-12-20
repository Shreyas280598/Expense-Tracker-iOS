import Foundation
import Observation

@MainActor
@Observable
final class DashboardViewModel {
    var accounts: [Account] = []
    var recentTransactions: [Transaction] = []
    var insights: FinancialInsights = .zero
    var splitSummary: SplitwiseSummary = .empty
    var splitGroups: [SplitGroup] = []
    var upcomingBills: [Subscription] = []
    var errorMessage: String?

    var accountsById: [UUID: Account] {
        Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
    }

    func load(using container: any AppContainerProtocol) async {
        do {
            async let loadedAccounts = container.expenseRepository.fetchAccounts()
            async let loadedTxs = container.expenseRepository.fetchTransactions()
            async let loadedBudgets = container.expenseRepository.fetchBudgets()
            async let loadedSubs = container.expenseRepository.fetchSubscriptions()
            async let loadedGroups = container.splitwiseRepository.fetchGroups()

            let accounts = try await loadedAccounts
            let transactions = try await loadedTxs
            let budgets = try await loadedBudgets
            let subs = try await loadedSubs
            let groups = try await loadedGroups

            self.accounts = accounts
            self.recentTransactions = Array(transactions.prefix(5))
            self.splitGroups = groups
            self.splitSummary = container.debtSimplifier.computeSummary(for: groups)
            self.upcomingBills = subs
                .filter(\.isActive)
                .sorted { $0.nextBillingDate < $1.nextBillingDate }
                .prefix(4)
                .map { $0 }

            self.insights = container.computeInsights.compute(
                accounts: accounts,
                transactions: transactions,
                budgets: budgets,
                monthlyIncomeTarget: container.appState.preferences.monthlyIncomeTarget,
                period: .thisMonth
            )
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func createAccount(
        name: String,
        type: AccountType,
        initialBalance: Double,
        colorHex: String,
        using container: any AppContainerProtocol
    ) async {
        let account = Account(
            name: name,
            type: type,
            balance: initialBalance,
            currencyCode: container.appState.preferences.currencyCode,
            colorHex: colorHex,
            iconName: type.defaultIcon
        )
        do {
            try await container.expenseRepository.saveAccount(account)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
