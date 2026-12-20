import Foundation
import Observation

@MainActor
@Observable
final class AnalyticsViewModel {
    var selectedPeriod: AnalyticsPeriod = .thisMonth
    var insights: FinancialInsights = .zero
    var selectedCategory: ExpenseCategory?
    var exportedCsvUrl: URL?
    var transactions: [Transaction] = []
    var accounts: [Account] = []
    var budgets: [Budget] = []

    func load(using container: any AppContainerProtocol) async {
        do {
            async let loadedAccounts = container.expenseRepository.fetchAccounts()
            async let loadedTxs = container.expenseRepository.fetchTransactions()
            async let loadedBudgets = container.expenseRepository.fetchBudgets()

            self.accounts = try await loadedAccounts
            self.transactions = try await loadedTxs
            self.budgets = try await loadedBudgets

            recompute(using: container)
        } catch {
            // Keep prior state
        }
    }

    func recompute(using container: any AppContainerProtocol) {
        self.insights = container.computeInsights.compute(
            accounts: accounts,
            transactions: transactions,
            budgets: budgets,
            monthlyIncomeTarget: container.appState.preferences.monthlyIncomeTarget,
            period: selectedPeriod
        )

        if !transactions.isEmpty {
            let accountsById = Dictionary(uniqueKeysWithValues: accounts.map { ($0.id, $0) })
            self.exportedCsvUrl = try? container.exportCsv.exportToTemporaryFile(
                transactions: transactions,
                accountsById: accountsById
            )
        } else {
            self.exportedCsvUrl = nil
        }
    }
}
