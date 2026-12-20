import Foundation
import Observation

@MainActor
@Observable
final class VaultViewModel {
    var budgets: [BudgetAlertItem] = []
    var goals: [SavingsGoal] = []
    var subscriptions: [Subscription] = []
    var accounts: [Account] = []
    var errorMessage: String?

    func load(using container: any AppContainerProtocol) async {
        do {
            async let loadedAccounts = container.expenseRepository.fetchAccounts()
            async let loadedTxs = container.expenseRepository.fetchTransactions()
            async let loadedBudgets = container.expenseRepository.fetchBudgets()
            async let loadedGoals = container.expenseRepository.fetchGoals()
            async let loadedSubs = container.expenseRepository.fetchSubscriptions()

            let accounts = try await loadedAccounts
            let transactions = try await loadedTxs
            let budgets = try await loadedBudgets

            self.accounts = accounts
            self.goals = try await loadedGoals
            self.subscriptions = try await loadedSubs

            let insights = container.computeInsights.compute(
                accounts: accounts,
                transactions: transactions,
                budgets: budgets,
                monthlyIncomeTarget: container.appState.preferences.monthlyIncomeTarget,
                period: .thisMonth
            )
            self.budgets = insights.budgetAlerts
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func saveBudget(
        category: ExpenseCategory,
        limit: Double,
        threshold: Int,
        using container: any AppContainerProtocol
    ) async {
        let budget = Budget(category: category, monthlyLimit: limit, alertThresholdPercent: threshold)
        do {
            try await container.expenseRepository.saveBudget(budget)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteBudget(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.deleteBudget(id: id)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func saveGoal(
        title: String,
        targetAmount: Double,
        currentAmount: Double,
        targetDate: Date,
        iconName: String,
        using container: any AppContainerProtocol
    ) async {
        let goal = SavingsGoal(
            title: title,
            targetAmount: targetAmount,
            currentAmount: currentAmount,
            targetDate: targetDate,
            iconName: iconName
        )
        do {
            try await container.expenseRepository.saveGoal(goal)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func boostGoal(id: UUID, amount: Double = 100, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.boostGoal(id: id, amount: amount)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteGoal(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.deleteGoal(id: id)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func saveSubscription(
        name: String,
        amount: Double,
        category: ExpenseCategory,
        cycle: BillingCycle,
        nextBillingDate: Date,
        accountId: UUID?,
        using container: any AppContainerProtocol
    ) async {
        let sub = Subscription(
            name: name,
            amount: amount,
            category: category,
            billingCycle: cycle,
            nextBillingDate: nextBillingDate,
            accountId: accountId,
            isActive: true
        )
        do {
            try await container.expenseRepository.saveSubscription(sub)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func toggleSubscription(id: UUID, isActive: Bool, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.toggleSubscription(id: id, isActive: isActive)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func paySubscriptionNow(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.paySubscription(
                id: id,
                defaultCurrencyCode: container.appState.preferences.currencyCode
            )
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteSubscription(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.expenseRepository.deleteSubscription(id: id)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
