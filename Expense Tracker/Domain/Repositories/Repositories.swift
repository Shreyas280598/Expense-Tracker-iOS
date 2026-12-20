import Foundation

@MainActor
protocol ExpenseRepositoryProtocol {
    func fetchAccounts() async throws -> [Account]
    func saveAccount(_ account: Account) async throws
    func deleteAccount(id: UUID) async throws
    func ensureMainWalletIfEmpty(currencyCode: String) async throws -> Account

    func fetchTransactions() async throws -> [Transaction]
    func addTransaction(_ transaction: Transaction, defaultCurrencyCode: String) async throws
    func updateTransaction(_ transaction: Transaction) async throws
    func deleteTransaction(id: UUID) async throws

    func fetchBudgets() async throws -> [Budget]
    func saveBudget(_ budget: Budget) async throws
    func deleteBudget(id: UUID) async throws

    func fetchGoals() async throws -> [SavingsGoal]
    func saveGoal(_ goal: SavingsGoal) async throws
    func boostGoal(id: UUID, amount: Double) async throws
    func deleteGoal(id: UUID) async throws

    func fetchSubscriptions() async throws -> [Subscription]
    func saveSubscription(_ subscription: Subscription) async throws
    func toggleSubscription(id: UUID, isActive: Bool) async throws
    func paySubscription(id: UUID, defaultCurrencyCode: String) async throws
    func deleteSubscription(id: UUID) async throws

    func clearAllData() async throws
}

@MainActor
protocol SplitwiseRepositoryProtocol {
    func fetchGroups() async throws -> [SplitGroup]
    func fetchGroup(id: UUID) async throws -> SplitGroup?
    func createGroup(name: String, categoryIcon: String, memberNames: [String], currentUserName: String) async throws -> SplitGroup
    func deleteGroup(id: UUID) async throws
    func addMember(to groupId: UUID, name: String) async throws
    func removeMember(memberId: UUID, from groupId: UUID) async throws
    func addExpense(_ expense: SplitExpense, to groupId: UUID) async throws
    func deleteExpense(id: UUID, from groupId: UUID) async throws
    func settleUp(groupId: UUID, transfer: SettlementTransfer) async throws
    func clearAllGroups() async throws
}

@MainActor
protocol PreferencesRepositoryProtocol {
    func loadPreferences() -> UserPreferences
    func savePreferences(_ preferences: UserPreferences)
    func resetPreferences()
}
