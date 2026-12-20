import Foundation
import SwiftData

@Model
final class AccountEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var typeRaw: String
    var balance: Double
    var currencyCode: String
    var colorHex: String
    var iconName: String
    var createdAt: Date

    init(
        id: UUID,
        name: String,
        typeRaw: String,
        balance: Double,
        currencyCode: String,
        colorHex: String,
        iconName: String,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.typeRaw = typeRaw
        self.balance = balance
        self.currencyCode = currencyCode
        self.colorHex = colorHex
        self.iconName = iconName
        self.createdAt = createdAt
    }
}

@Model
final class TransactionEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var amount: Double
    var typeRaw: String
    var categoryRaw: String
    var accountId: UUID
    var toAccountId: UUID?
    var date: Date
    var merchant: String
    var notes: String
    var tagsRaw: String
    var paymentMethod: String
    var isRecurring: Bool
    var recurrenceIntervalRaw: String?
    var splitGroupId: UUID?
    var createdAt: Date

    init(
        id: UUID,
        title: String,
        amount: Double,
        typeRaw: String,
        categoryRaw: String,
        accountId: UUID,
        toAccountId: UUID?,
        date: Date,
        merchant: String,
        notes: String,
        tagsRaw: String,
        paymentMethod: String,
        isRecurring: Bool,
        recurrenceIntervalRaw: String?,
        splitGroupId: UUID?,
        createdAt: Date
    ) {
        self.id = id
        self.title = title
        self.amount = amount
        self.typeRaw = typeRaw
        self.categoryRaw = categoryRaw
        self.accountId = accountId
        self.toAccountId = toAccountId
        self.date = date
        self.merchant = merchant
        self.notes = notes
        self.tagsRaw = tagsRaw
        self.paymentMethod = paymentMethod
        self.isRecurring = isRecurring
        self.recurrenceIntervalRaw = recurrenceIntervalRaw
        self.splitGroupId = splitGroupId
        self.createdAt = createdAt
    }
}

@Model
final class BudgetEntity {
    @Attribute(.unique) var id: UUID
    var categoryRaw: String
    var monthlyLimit: Double
    var alertThresholdPercent: Int
    var createdAt: Date

    init(
        id: UUID,
        categoryRaw: String,
        monthlyLimit: Double,
        alertThresholdPercent: Int,
        createdAt: Date
    ) {
        self.id = id
        self.categoryRaw = categoryRaw
        self.monthlyLimit = monthlyLimit
        self.alertThresholdPercent = alertThresholdPercent
        self.createdAt = createdAt
    }
}

@Model
final class SavingsGoalEntity {
    @Attribute(.unique) var id: UUID
    var title: String
    var targetAmount: Double
    var currentAmount: Double
    var targetDate: Date
    var iconName: String
    var colorHex: String
    var createdAt: Date

    init(
        id: UUID,
        title: String,
        targetAmount: Double,
        currentAmount: Double,
        targetDate: Date,
        iconName: String,
        colorHex: String,
        createdAt: Date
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
}

@Model
final class SubscriptionEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var amount: Double
    var categoryRaw: String
    var billingCycleRaw: String
    var nextBillingDate: Date
    var accountId: UUID?
    var isActive: Bool
    var iconName: String
    var createdAt: Date

    init(
        id: UUID,
        name: String,
        amount: Double,
        categoryRaw: String,
        billingCycleRaw: String,
        nextBillingDate: Date,
        accountId: UUID?,
        isActive: Bool,
        iconName: String,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.amount = amount
        self.categoryRaw = categoryRaw
        self.billingCycleRaw = billingCycleRaw
        self.nextBillingDate = nextBillingDate
        self.accountId = accountId
        self.isActive = isActive
        self.iconName = iconName
        self.createdAt = createdAt
    }
}

@Model
final class SplitGroupEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var categoryIcon: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \SplitMemberEntity.group)
    var members: [SplitMemberEntity] = []

    @Relationship(deleteRule: .cascade, inverse: \SplitExpenseEntity.group)
    var expenses: [SplitExpenseEntity] = []

    init(
        id: UUID,
        name: String,
        categoryIcon: String,
        createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.categoryIcon = categoryIcon
        self.createdAt = createdAt
    }
}

@Model
final class SplitMemberEntity {
    @Attribute(.unique) var id: UUID
    var name: String
    var isCurrentUser: Bool
    var avatarColorHex: String
    var createdAt: Date
    var group: SplitGroupEntity?

    init(
        id: UUID,
        name: String,
        isCurrentUser: Bool,
        avatarColorHex: String,
        createdAt: Date = Date(),
        group: SplitGroupEntity? = nil
    ) {
        self.id = id
        self.name = name
        self.isCurrentUser = isCurrentUser
        self.avatarColorHex = avatarColorHex
        self.createdAt = createdAt
        self.group = group
    }
}

@Model
final class SplitExpenseEntity {
    @Attribute(.unique) var id: UUID
    var groupId: UUID
    var title: String
    var amount: Double
    var paidByMemberId: UUID
    var splitModeRaw: String
    var date: Date
    var notes: String
    var isSettlement: Bool
    var group: SplitGroupEntity?

    @Relationship(deleteRule: .cascade, inverse: \SplitShareEntity.expense)
    var shares: [SplitShareEntity] = []

    init(
        id: UUID,
        groupId: UUID,
        title: String,
        amount: Double,
        paidByMemberId: UUID,
        splitModeRaw: String,
        date: Date,
        notes: String,
        isSettlement: Bool,
        group: SplitGroupEntity? = nil
    ) {
        self.id = id
        self.groupId = groupId
        self.title = title
        self.amount = amount
        self.paidByMemberId = paidByMemberId
        self.splitModeRaw = splitModeRaw
        self.date = date
        self.notes = notes
        self.isSettlement = isSettlement
        self.group = group
    }
}

@Model
final class SplitShareEntity {
    @Attribute(.unique) var id: UUID
    var memberId: UUID
    var amount: Double
    var percentage: Double
    var sharesCount: Double
    var expense: SplitExpenseEntity?

    init(
        id: UUID,
        memberId: UUID,
        amount: Double,
        percentage: Double,
        sharesCount: Double,
        expense: SplitExpenseEntity? = nil
    ) {
        self.id = id
        self.memberId = memberId
        self.amount = amount
        self.percentage = percentage
        self.sharesCount = sharesCount
        self.expense = expense
    }
}
