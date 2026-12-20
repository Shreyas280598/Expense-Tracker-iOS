import Foundation
import SwiftData
import Testing
@testable import Expense_Tracker

@MainActor
struct ComputeFinancialInsightsTests {
    private let insightsUseCase = ComputeFinancialInsightsUseCase()
    private let csvUseCase = ExportTransactionsCsvUseCase()

    @Test func emptyAccountsAndTransactionsReturnZeroHealthScoreAndZeroSavingsRate() {
        let insights = insightsUseCase.compute(
            accounts: [],
            transactions: [],
            budgets: [],
            monthlyIncomeTarget: 5000,
            period: .thisMonth
        )

        #expect(insights.healthScore == 0)
        #expect(insights.savingsRatePercent == 0)
        #expect(insights.netBalance == 0)
        #expect(insights.dailyBurnRate == 0)
        #expect(insights.projectedMonthlySpend == 0)
        #expect(insights.sevenDayPulse.count == 7)
    }

    @Test func computesCashFlowBurnRateAndBudgetAlertsAccurately() {
        let now = Date()
        let account = Account(name: "Checking", type: .bank, balance: 2500.0)
        let salary = Transaction(
            title: "Salary",
            amount: 4000.0,
            type: .income,
            category: .salary,
            accountId: account.id,
            date: now
        )
        let dining = Transaction(
            title: "Dinner",
            amount: 1000.0,
            type: .expense,
            category: .food,
            accountId: account.id,
            date: now
        )
        let budget = Budget(category: .food, monthlyLimit: 800.0, alertThresholdPercent: 80)

        let insights = insightsUseCase.compute(
            accounts: [account],
            transactions: [salary, dining],
            budgets: [budget],
            monthlyIncomeTarget: 4000.0,
            period: .thisMonth,
            now: now
        )

        #expect(insights.netBalance == 2500.0)
        #expect(insights.periodIncome == 4000.0)
        #expect(insights.periodExpense == 1000.0)
        #expect(insights.netCashFlow == 3000.0)
        #expect(abs(insights.savingsRatePercent - 75.0) < 0.01)
        #expect(insights.healthScore > 0 && insights.healthScore <= 99)
        #expect(insights.budgetAlerts.count == 1)
        #expect(insights.budgetAlerts[0].isOverBudget == true)
    }

    @Test func csvExportEscapesRFC4180FieldsProperly() {
        let account = Account(name: "Main Wallet", balance: 0)
        let tx = Transaction(
            title: "Coffee, Pastry",
            amount: 12.50,
            type: .expense,
            category: .food,
            accountId: account.id,
            merchant: "Joe's \"Cafe\"",
            notes: "Line 1\nLine 2"
        )

        let csv = csvUseCase.export(transactions: [tx], accountsById: [account.id: account])
        #expect(csv.contains("\"Coffee, Pastry\""))
        #expect(csv.contains("\"Joe's \"\"Cafe\"\"\""))
        #expect(csv.contains("\"Line 1\nLine 2\""))
    }

    @Test func freshRepositoryStartsEmptyAndAutoCreatesMainWalletAtomically() async throws {
        let schema = Schema([
            AccountEntity.self,
            TransactionEntity.self,
            BudgetEntity.self,
            SavingsGoalEntity.self,
            SubscriptionEntity.self,
            SplitGroupEntity.self,
            SplitMemberEntity.self,
            SplitExpenseEntity.self,
            SplitShareEntity.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let modelContainer = try ModelContainer(for: schema, configurations: [config])
        let repo = SwiftDataExpenseRepository(context: modelContainer.mainContext)

        // Fresh install starts with 0 data
        let initialAccounts = try await repo.fetchAccounts()
        let initialTransactions = try await repo.fetchTransactions()
        let initialBudgets = try await repo.fetchBudgets()
        let initialGoals = try await repo.fetchGoals()
        let initialSubs = try await repo.fetchSubscriptions()
        #expect(initialAccounts.isEmpty)
        #expect(initialTransactions.isEmpty)
        #expect(initialBudgets.isEmpty)
        #expect(initialGoals.isEmpty)
        #expect(initialSubs.isEmpty)

        // Adding a transaction with no existing account auto-creates Main Wallet (balance 0.0) and deducts atomically
        let tx = Transaction(
            title: "Groceries",
            amount: 45.0,
            type: .expense,
            category: .food,
            accountId: UUID()
        )
        try await repo.addTransaction(tx, defaultCurrencyCode: "USD")

        let accounts = try await repo.fetchAccounts()
        #expect(accounts.count == 1)
        #expect(accounts[0].name == "Main Wallet")
        #expect(abs(accounts[0].balance - (-45.0)) < 0.001)

        // Editing transaction updates balance atomically
        var updatedTx = try await repo.fetchTransactions()[0]
        updatedTx.amount = 25.0
        try await repo.updateTransaction(updatedTx)
        let afterEditAccounts = try await repo.fetchAccounts()
        #expect(abs(afterEditAccounts[0].balance - (-25.0)) < 0.001)

        // Deleting transaction restores balance atomically
        try await repo.deleteTransaction(id: updatedTx.id)
        let afterDeleteAccounts = try await repo.fetchAccounts()
        #expect(abs(afterDeleteAccounts[0].balance - 0.0) < 0.001)
    }
}
