import Foundation
import SwiftData

@MainActor
final class SwiftDataExpenseRepository: ExpenseRepositoryProtocol {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - Accounts

    func fetchAccounts() async throws -> [Account] {
        let descriptor = FetchDescriptor<AccountEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func saveAccount(_ account: Account) async throws {
        if let existing = try findAccountEntity(id: account.id) {
            existing.name = account.name
            existing.typeRaw = account.type.rawValue
            existing.balance = account.balance
            existing.currencyCode = account.currencyCode
            existing.colorHex = account.colorHex
            existing.iconName = account.iconName
        } else {
            context.insert(EntityMapper.toEntity(account))
        }
        try context.save()
    }

    func deleteAccount(id: UUID) async throws {
        if let entity = try findAccountEntity(id: id) {
            context.delete(entity)
            try context.save()
        }
    }

    func ensureMainWalletIfEmpty(currencyCode: String) async throws -> Account {
        let existing = try await fetchAccounts()
        if let first = existing.first {
            return first
        }
        let mainWallet = Account(
            name: "Main Wallet",
            type: .wallet,
            balance: 0.0,
            currencyCode: currencyCode,
            colorHex: "#10B981",
            iconName: "wallet.bifold.fill"
        )
        context.insert(EntityMapper.toEntity(mainWallet))
        try context.save()
        return mainWallet
    }

    // MARK: - Transactions (Atomic Balance Updates)

    func fetchTransactions() async throws -> [Transaction] {
        let descriptor = FetchDescriptor<TransactionEntity>(
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func addTransaction(_ transaction: Transaction, defaultCurrencyCode: String) async throws {
        var resolvedTx = transaction
        if try findAccountEntity(id: resolvedTx.accountId) == nil {
            let wallet = try await ensureMainWalletIfEmpty(currencyCode: defaultCurrencyCode)
            resolvedTx.accountId = wallet.id
        }

        let entity = EntityMapper.toEntity(resolvedTx)
        context.insert(entity)

        try applyBalanceDelta(
            type: resolvedTx.type,
            amount: resolvedTx.amount,
            accountId: resolvedTx.accountId,
            toAccountId: resolvedTx.toAccountId,
            isReversal: false
        )

        try context.save()
    }

    func updateTransaction(_ transaction: Transaction) async throws {
        guard let existing = try findTransactionEntity(id: transaction.id) else {
            return
        }

        let oldType = TransactionType(rawValue: existing.typeRaw) ?? .expense
        // Reverse old impact first
        try applyBalanceDelta(
            type: oldType,
            amount: existing.amount,
            accountId: existing.accountId,
            toAccountId: existing.toAccountId,
            isReversal: true
        )

        // Update stored fields
        existing.title = transaction.title
        existing.amount = transaction.amount
        existing.typeRaw = transaction.type.rawValue
        existing.categoryRaw = transaction.category.rawValue
        existing.accountId = transaction.accountId
        existing.toAccountId = transaction.toAccountId
        existing.date = transaction.date
        existing.merchant = transaction.merchant
        existing.notes = transaction.notes
        existing.tagsRaw = transaction.tags.joined(separator: ",")
        existing.paymentMethod = transaction.paymentMethod
        existing.isRecurring = transaction.isRecurring
        existing.recurrenceIntervalRaw = transaction.recurrenceInterval?.rawValue
        existing.splitGroupId = transaction.splitGroupId

        // Apply new impact
        try applyBalanceDelta(
            type: transaction.type,
            amount: transaction.amount,
            accountId: transaction.accountId,
            toAccountId: transaction.toAccountId,
            isReversal: false
        )

        try context.save()
    }

    func deleteTransaction(id: UUID) async throws {
        guard let existing = try findTransactionEntity(id: id) else { return }
        let oldType = TransactionType(rawValue: existing.typeRaw) ?? .expense
        try applyBalanceDelta(
            type: oldType,
            amount: existing.amount,
            accountId: existing.accountId,
            toAccountId: existing.toAccountId,
            isReversal: true
        )
        context.delete(existing)
        try context.save()
    }

    // MARK: - Budgets

    func fetchBudgets() async throws -> [Budget] {
        let descriptor = FetchDescriptor<BudgetEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func saveBudget(_ budget: Budget) async throws {
        if let existing = try findBudgetEntity(id: budget.id) {
            existing.categoryRaw = budget.category.rawValue
            existing.monthlyLimit = budget.monthlyLimit
            existing.alertThresholdPercent = budget.alertThresholdPercent
        } else {
            context.insert(EntityMapper.toEntity(budget))
        }
        try context.save()
    }

    func deleteBudget(id: UUID) async throws {
        if let entity = try findBudgetEntity(id: id) {
            context.delete(entity)
            try context.save()
        }
    }

    // MARK: - Savings Goals

    func fetchGoals() async throws -> [SavingsGoal] {
        let descriptor = FetchDescriptor<SavingsGoalEntity>(
            sortBy: [SortDescriptor(\.targetDate, order: .forward)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func saveGoal(_ goal: SavingsGoal) async throws {
        if let existing = try findGoalEntity(id: goal.id) {
            existing.title = goal.title
            existing.targetAmount = goal.targetAmount
            existing.currentAmount = goal.currentAmount
            existing.targetDate = goal.targetDate
            existing.iconName = goal.iconName
            existing.colorHex = goal.colorHex
        } else {
            context.insert(EntityMapper.toEntity(goal))
        }
        try context.save()
    }

    func boostGoal(id: UUID, amount: Double) async throws {
        guard let entity = try findGoalEntity(id: id) else { return }
        entity.currentAmount = max(0, entity.currentAmount + amount)
        try context.save()
    }

    func deleteGoal(id: UUID) async throws {
        if let entity = try findGoalEntity(id: id) {
            context.delete(entity)
            try context.save()
        }
    }

    // MARK: - Subscriptions

    func fetchSubscriptions() async throws -> [Subscription] {
        let descriptor = FetchDescriptor<SubscriptionEntity>(
            sortBy: [SortDescriptor(\.nextBillingDate, order: .forward)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func saveSubscription(_ subscription: Subscription) async throws {
        if let existing = try findSubscriptionEntity(id: subscription.id) {
            existing.name = subscription.name
            existing.amount = subscription.amount
            existing.categoryRaw = subscription.category.rawValue
            existing.billingCycleRaw = subscription.billingCycle.rawValue
            existing.nextBillingDate = subscription.nextBillingDate
            existing.accountId = subscription.accountId
            existing.isActive = subscription.isActive
            existing.iconName = subscription.iconName
        } else {
            context.insert(EntityMapper.toEntity(subscription))
        }
        try context.save()
    }

    func toggleSubscription(id: UUID, isActive: Bool) async throws {
        guard let entity = try findSubscriptionEntity(id: id) else { return }
        entity.isActive = isActive
        try context.save()
    }

    func paySubscription(id: UUID, defaultCurrencyCode: String) async throws {
        guard let subEntity = try findSubscriptionEntity(id: id) else { return }

        let targetAccountId: UUID
        if let assignedId = subEntity.accountId, try findAccountEntity(id: assignedId) != nil {
            targetAccountId = assignedId
        } else {
            let wallet = try await ensureMainWalletIfEmpty(currencyCode: defaultCurrencyCode)
            targetAccountId = wallet.id
        }

        let category = ExpenseCategory(rawValue: subEntity.categoryRaw) ?? .subscriptions
        let cycle = BillingCycle(rawValue: subEntity.billingCycleRaw) ?? .monthly

        let tx = Transaction(
            title: subEntity.name,
            amount: subEntity.amount,
            type: .expense,
            category: category,
            accountId: targetAccountId,
            date: Date(),
            merchant: subEntity.name,
            notes: "Subscription payment",
            tags: ["subscription"],
            paymentMethod: PaymentMethod.card.rawValue,
            isRecurring: true,
            recurrenceInterval: cycle == .weekly ? .weekly : (cycle == .yearly ? .yearly : .monthly)
        )

        context.insert(EntityMapper.toEntity(tx))
        try applyBalanceDelta(
            type: .expense,
            amount: tx.amount,
            accountId: targetAccountId,
            toAccountId: nil,
            isReversal: false
        )

        subEntity.nextBillingDate = cycle.nextDate(from: subEntity.nextBillingDate)
        try context.save()
    }

    func deleteSubscription(id: UUID) async throws {
        if let entity = try findSubscriptionEntity(id: id) {
            context.delete(entity)
            try context.save()
        }
    }

    // MARK: - Clear All

    func clearAllData() async throws {
        try context.delete(model: TransactionEntity.self)
        try context.delete(model: AccountEntity.self)
        try context.delete(model: BudgetEntity.self)
        try context.delete(model: SavingsGoalEntity.self)
        try context.delete(model: SubscriptionEntity.self)
        try context.save()
    }

    // MARK: - Private Helpers

    private func applyBalanceDelta(
        type: TransactionType,
        amount: Double,
        accountId: UUID,
        toAccountId: UUID?,
        isReversal: Bool
    ) throws {
        let sign = isReversal ? -1.0 : 1.0
        guard let sourceAccount = try findAccountEntity(id: accountId) else { return }

        switch type {
        case .expense:
            sourceAccount.balance -= amount * sign
        case .income:
            sourceAccount.balance += amount * sign
        case .transfer:
            sourceAccount.balance -= amount * sign
            if let toId = toAccountId, let destinationAccount = try findAccountEntity(id: toId) {
                destinationAccount.balance += amount * sign
            }
        }
    }

    private func findAccountEntity(id: UUID) throws -> AccountEntity? {
        let descriptor = FetchDescriptor<AccountEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }

    private func findTransactionEntity(id: UUID) throws -> TransactionEntity? {
        let descriptor = FetchDescriptor<TransactionEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }

    private func findBudgetEntity(id: UUID) throws -> BudgetEntity? {
        let descriptor = FetchDescriptor<BudgetEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }

    private func findGoalEntity(id: UUID) throws -> SavingsGoalEntity? {
        let descriptor = FetchDescriptor<SavingsGoalEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }

    private func findSubscriptionEntity(id: UUID) throws -> SubscriptionEntity? {
        let descriptor = FetchDescriptor<SubscriptionEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }
}
