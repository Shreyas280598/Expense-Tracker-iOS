import Foundation
import SwiftUI

enum TransactionType: String, Codable, CaseIterable, Identifiable, Sendable {
    case expense
    case income
    case transfer

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .expense: return "Expense"
        case .income: return "Income"
        case .transfer: return "Transfer"
        }
    }

    var systemImage: String {
        switch self {
        case .expense: return "arrow.up.right"
        case .income: return "arrow.down.left"
        case .transfer: return "arrow.left.arrow.right"
        }
    }
}

enum ExpenseCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    // Expense categories
    case food
    case transport
    case shopping
    case entertainment
    case utilities
    case health
    case travel
    case education
    case housing
    case subscriptions
    case other

    // Income categories
    case salary
    case freelance
    case investment
    case gift
    case refund
    case otherIncome

    // Transfer
    case transfer

    var id: String { rawValue }

    static var expenseCategories: [ExpenseCategory] {
        [.food, .transport, .shopping, .entertainment, .utilities, .health, .travel, .education, .housing, .subscriptions, .other]
    }

    static var incomeCategories: [ExpenseCategory] {
        [.salary, .freelance, .investment, .gift, .refund, .otherIncome]
    }

    static func categories(for type: TransactionType) -> [ExpenseCategory] {
        switch type {
        case .expense: return expenseCategories
        case .income: return incomeCategories
        case .transfer: return [.transfer]
        }
    }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .food: return "Food & Dining"
        case .transport: return "Transport"
        case .shopping: return "Shopping"
        case .entertainment: return "Entertainment"
        case .utilities: return "Utilities"
        case .health: return "Health"
        case .travel: return "Travel"
        case .education: return "Education"
        case .housing: return "Housing"
        case .subscriptions: return "Subscriptions"
        case .other: return "Other"
        case .salary: return "Salary"
        case .freelance: return "Freelance"
        case .investment: return "Investment"
        case .gift: return "Gift"
        case .refund: return "Refund"
        case .otherIncome: return "Other Income"
        case .transfer: return "Transfer"
        }
    }

    var rawEnglishTitle: String {
        switch self {
        case .food: return "Food & Dining"
        case .transport: return "Transport"
        case .shopping: return "Shopping"
        case .entertainment: return "Entertainment"
        case .utilities: return "Utilities"
        case .health: return "Health"
        case .travel: return "Travel"
        case .education: return "Education"
        case .housing: return "Housing"
        case .subscriptions: return "Subscriptions"
        case .other: return "Other"
        case .salary: return "Salary"
        case .freelance: return "Freelance"
        case .investment: return "Investment"
        case .gift: return "Gift"
        case .refund: return "Refund"
        case .otherIncome: return "Other Income"
        case .transfer: return "Transfer"
        }
    }

    var systemImage: String {
        switch self {
        case .food: return "fork.knife"
        case .transport: return "car.fill"
        case .shopping: return "bag.fill"
        case .entertainment: return "tv.fill"
        case .utilities: return "bolt.fill"
        case .health: return "heart.fill"
        case .travel: return "airplane"
        case .education: return "book.fill"
        case .housing: return "house.fill"
        case .subscriptions: return "repeat.circle.fill"
        case .other: return "square.grid.2x2.fill"
        case .salary: return "banknote.fill"
        case .freelance: return "laptopcomputer"
        case .investment: return "chart.line.uptrend.xyaxis"
        case .gift: return "gift.fill"
        case .refund: return "arrow.uturn.backward.circle.fill"
        case .otherIncome: return "plus.circle.fill"
        case .transfer: return "arrow.left.arrow.right.circle.fill"
        }
    }

    var colorHex: String {
        switch self {
        case .food: return "#FF7A59"
        case .transport: return "#3B82F6"
        case .shopping: return "#EC4899"
        case .entertainment: return "#A855F7"
        case .utilities: return "#F59E0B"
        case .health: return "#EF4444"
        case .travel: return "#06B6D4"
        case .education: return "#6366F1"
        case .housing: return "#14B8A6"
        case .subscriptions: return "#8B5CF6"
        case .other: return "#64748B"
        case .salary: return "#10B981"
        case .freelance: return "#22C55E"
        case .investment: return "#0EA5E9"
        case .gift: return "#F43F5E"
        case .refund: return "#84CC16"
        case .otherIncome: return "#10B981"
        case .transfer: return "#6366F1"
        }
    }
}

enum AccountType: String, Codable, CaseIterable, Identifiable, Sendable {
    case wallet
    case bank
    case creditCard
    case cash
    case savings
    case investment

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .wallet: return "Wallet"
        case .bank: return "Bank"
        case .creditCard: return "Credit Card"
        case .cash: return "Cash"
        case .savings: return "Savings"
        case .investment: return "Investment"
        }
    }

    var defaultIcon: String {
        switch self {
        case .wallet: return "wallet.bifold.fill"
        case .bank: return "building.columns.fill"
        case .creditCard: return "creditcard.fill"
        case .cash: return "banknote.fill"
        case .savings: return "shield.checkered"
        case .investment: return "chart.xyaxis.line"
        }
    }
}

enum RecurrenceInterval: String, Codable, CaseIterable, Identifiable, Sendable {
    case weekly
    case monthly
    case yearly

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .yearly: return "Yearly"
        }
    }
}

enum BillingCycle: String, Codable, CaseIterable, Identifiable, Sendable {
    case weekly
    case monthly
    case quarterly
    case yearly

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        case .quarterly: return "Quarterly"
        case .yearly: return "Yearly"
        }
    }

    func nextDate(from date: Date, calendar: Calendar = .current) -> Date {
        switch self {
        case .weekly:
            return calendar.date(byAdding: .day, value: 7, to: date) ?? date
        case .monthly:
            return calendar.date(byAdding: .month, value: 1, to: date) ?? date
        case .quarterly:
            return calendar.date(byAdding: .month, value: 3, to: date) ?? date
        case .yearly:
            return calendar.date(byAdding: .year, value: 1, to: date) ?? date
        }
    }
}

enum PaymentMethod: String, Codable, CaseIterable, Identifiable, Sendable {
    case card = "Card"
    case cash = "Cash"
    case bankTransfer = "Bank Transfer"
    case upi = "Instant Pay"
    case wallet = "Wallet"

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .card: return "Card"
        case .cash: return "Cash"
        case .bankTransfer: return "Bank Transfer"
        case .upi: return "Instant Pay"
        case .wallet: return "Wallet"
        }
    }

    var systemImage: String {
        switch self {
        case .card: return "creditcard.fill"
        case .cash: return "banknote.fill"
        case .bankTransfer: return "building.columns.fill"
        case .upi: return "bolt.horizontal.fill"
        case .wallet: return "wallet.bifold.fill"
        }
    }
}

struct Account: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var type: AccountType
    var balance: Double
    var currencyCode: String
    var colorHex: String
    var iconName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        type: AccountType = .wallet,
        balance: Double = 0.0,
        currencyCode: String = "USD",
        colorHex: String = "#10B981",
        iconName: String = "wallet.bifold.fill",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.type = type
        self.balance = balance
        self.currencyCode = currencyCode
        self.colorHex = colorHex
        self.iconName = iconName
        self.createdAt = createdAt
    }
}

struct Transaction: Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var amount: Double
    var type: TransactionType
    var category: ExpenseCategory
    var accountId: UUID
    var toAccountId: UUID?
    var date: Date
    var merchant: String
    var notes: String
    var tags: [String]
    var paymentMethod: String
    var isRecurring: Bool
    var recurrenceInterval: RecurrenceInterval?
    var splitGroupId: UUID?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        amount: Double,
        type: TransactionType,
        category: ExpenseCategory,
        accountId: UUID,
        toAccountId: UUID? = nil,
        date: Date = Date(),
        merchant: String = "",
        notes: String = "",
        tags: [String] = [],
        paymentMethod: String = PaymentMethod.wallet.rawValue,
        isRecurring: Bool = false,
        recurrenceInterval: RecurrenceInterval? = nil,
        splitGroupId: UUID? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.type = type
        self.category = category
        self.accountId = accountId
        self.toAccountId = toAccountId
        self.date = date
        self.merchant = merchant
        self.notes = notes
        self.tags = tags
        self.paymentMethod = paymentMethod
        self.isRecurring = isRecurring
        self.recurrenceInterval = recurrenceInterval
        self.splitGroupId = splitGroupId
        self.createdAt = createdAt
    }
}

struct Budget: Identifiable, Hashable, Sendable {
    let id: UUID
    var category: ExpenseCategory
    var monthlyLimit: Double
    var alertThresholdPercent: Int
    var createdAt: Date

    init(
        id: UUID = UUID(),
        category: ExpenseCategory,
        monthlyLimit: Double,
        alertThresholdPercent: Int = 80,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.category = category
        self.monthlyLimit = monthlyLimit
        self.alertThresholdPercent = alertThresholdPercent
        self.createdAt = createdAt
    }
}

struct SavingsGoal: Identifiable, Hashable, Sendable {
    let id: UUID
    var title: String
    var targetAmount: Double
    var currentAmount: Double
    var targetDate: Date
    var iconName: String
    var colorHex: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        targetAmount: Double,
        currentAmount: Double = 0.0,
        targetDate: Date = Calendar.current.date(byAdding: .month, value: 6, to: Date()) ?? Date(),
        iconName: String = "target",
        colorHex: String = "#06B6D4",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.targetAmount = targetAmount
        self.currentAmount = currentAmount
        self.targetDate = targetDate
        self.iconName = iconName
        self.colorHex = colorHex
        self.createdAt = createdAt
    }

    var progress: Double {
        guard targetAmount > 0 else { return 0 }
        return min(max(currentAmount / targetAmount, 0), 1)
    }
}

struct Subscription: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var amount: Double
    var category: ExpenseCategory
    var billingCycle: BillingCycle
    var nextBillingDate: Date
    var accountId: UUID?
    var isActive: Bool
    var iconName: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        amount: Double,
        category: ExpenseCategory = .subscriptions,
        billingCycle: BillingCycle = .monthly,
        nextBillingDate: Date = Date(),
        accountId: UUID? = nil,
        isActive: Bool = true,
        iconName: String = "repeat.circle.fill",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.category = category
        self.billingCycle = billingCycle
        self.nextBillingDate = nextBillingDate
        self.accountId = accountId
        self.isActive = isActive
        self.iconName = iconName
        self.createdAt = createdAt
    }
}

enum AnalyticsPeriod: String, CaseIterable, Identifiable, Sendable {
    case thisMonth
    case lastMonth
    case last30Days

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .thisMonth: return "This Month"
        case .lastMonth: return "Last Month"
        case .last30Days: return "Last 30 Days"
        }
    }
}

enum AppThemeMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .system: return "System"
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

enum CurrencyOption: String, CaseIterable, Identifiable, Sendable {
    case usd = "$"
    case inr = "₹"
    case eur = "€"
    case gbp = "£"
    case jpy = "¥"

    var id: String { rawValue }

    var symbol: String { rawValue }

    var code: String {
        switch self {
        case .usd: return "USD"
        case .inr: return "INR"
        case .eur: return "EUR"
        case .gbp: return "GBP"
        case .jpy: return "JPY"
        }
    }

    var displayName: String {
        "\(symbol) \(code)"
    }
}

struct UserPreferences: Equatable, Sendable {
    var displayName: String
    var currencySymbol: String
    var currencyCode: String
    var monthlyIncomeTarget: Double
    var themeMode: AppThemeMode
    var dynamicAccentEnabled: Bool
    var hasCompletedOnboarding: Bool

    static let `default` = UserPreferences(
        displayName: "",
        currencySymbol: "$",
        currencyCode: "USD",
        monthlyIncomeTarget: 0,
        themeMode: .system,
        dynamicAccentEnabled: true,
        hasCompletedOnboarding: false
    )
}
