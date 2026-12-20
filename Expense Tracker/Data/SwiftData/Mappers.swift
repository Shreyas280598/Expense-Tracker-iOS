import Foundation

enum EntityMapper {
    static func toDomain(_ entity: AccountEntity) -> Account {
        Account(
            id: entity.id,
            name: entity.name,
            type: AccountType(rawValue: entity.typeRaw) ?? .wallet,
            balance: entity.balance,
            currencyCode: entity.currencyCode,
            colorHex: entity.colorHex,
            iconName: entity.iconName,
            createdAt: entity.createdAt
        )
    }

    static func toEntity(_ model: Account) -> AccountEntity {
        AccountEntity(
            id: model.id,
            name: model.name,
            typeRaw: model.type.rawValue,
            balance: model.balance,
            currencyCode: model.currencyCode,
            colorHex: model.colorHex,
            iconName: model.iconName,
            createdAt: model.createdAt
        )
    }

    static func toDomain(_ entity: TransactionEntity) -> Transaction {
        let tags = entity.tagsRaw
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        return Transaction(
            id: entity.id,
            title: entity.title,
            amount: entity.amount,
            type: TransactionType(rawValue: entity.typeRaw) ?? .expense,
            category: ExpenseCategory(rawValue: entity.categoryRaw) ?? .other,
            accountId: entity.accountId,
            toAccountId: entity.toAccountId,
            date: entity.date,
            merchant: entity.merchant,
            notes: entity.notes,
            tags: tags,
            paymentMethod: entity.paymentMethod,
            isRecurring: entity.isRecurring,
            recurrenceInterval: entity.recurrenceIntervalRaw.flatMap { RecurrenceInterval(rawValue: $0) },
            splitGroupId: entity.splitGroupId,
            createdAt: entity.createdAt
        )
    }

    static func toEntity(_ model: Transaction) -> TransactionEntity {
        TransactionEntity(
            id: model.id,
            title: model.title,
            amount: model.amount,
            typeRaw: model.type.rawValue,
            categoryRaw: model.category.rawValue,
            accountId: model.accountId,
            toAccountId: model.toAccountId,
            date: model.date,
            merchant: model.merchant,
            notes: model.notes,
            tagsRaw: model.tags.joined(separator: ","),
            paymentMethod: model.paymentMethod,
            isRecurring: model.isRecurring,
            recurrenceIntervalRaw: model.recurrenceInterval?.rawValue,
            splitGroupId: model.splitGroupId,
            createdAt: model.createdAt
        )
    }

    static func toDomain(_ entity: BudgetEntity) -> Budget {
        Budget(
            id: entity.id,
            category: ExpenseCategory(rawValue: entity.categoryRaw) ?? .other,
            monthlyLimit: entity.monthlyLimit,
            alertThresholdPercent: entity.alertThresholdPercent,
            createdAt: entity.createdAt
        )
    }

    static func toEntity(_ model: Budget) -> BudgetEntity {
        BudgetEntity(
            id: model.id,
            categoryRaw: model.category.rawValue,
            monthlyLimit: model.monthlyLimit,
            alertThresholdPercent: model.alertThresholdPercent,
            createdAt: model.createdAt
        )
    }

    static func toDomain(_ entity: SavingsGoalEntity) -> SavingsGoal {
        SavingsGoal(
            id: entity.id,
            title: entity.title,
            targetAmount: entity.targetAmount,
            currentAmount: entity.currentAmount,
            targetDate: entity.targetDate,
            iconName: entity.iconName,
            colorHex: entity.colorHex,
            createdAt: entity.createdAt
        )
    }

    static func toEntity(_ model: SavingsGoal) -> SavingsGoalEntity {
        SavingsGoalEntity(
            id: model.id,
            title: model.title,
            targetAmount: model.targetAmount,
            currentAmount: model.currentAmount,
            targetDate: model.targetDate,
            iconName: model.iconName,
            colorHex: model.colorHex,
            createdAt: model.createdAt
        )
    }

    static func toDomain(_ entity: SubscriptionEntity) -> Subscription {
        Subscription(
            id: entity.id,
            name: entity.name,
            amount: entity.amount,
            category: ExpenseCategory(rawValue: entity.categoryRaw) ?? .subscriptions,
            billingCycle: BillingCycle(rawValue: entity.billingCycleRaw) ?? .monthly,
            nextBillingDate: entity.nextBillingDate,
            accountId: entity.accountId,
            isActive: entity.isActive,
            iconName: entity.iconName,
            createdAt: entity.createdAt
        )
    }

    static func toEntity(_ model: Subscription) -> SubscriptionEntity {
        SubscriptionEntity(
            id: model.id,
            name: model.name,
            amount: model.amount,
            categoryRaw: model.category.rawValue,
            billingCycleRaw: model.billingCycle.rawValue,
            nextBillingDate: model.nextBillingDate,
            accountId: model.accountId,
            isActive: model.isActive,
            iconName: model.iconName,
            createdAt: model.createdAt
        )
    }

    static func toDomain(_ entity: SplitMemberEntity) -> SplitMember {
        SplitMember(
            id: entity.id,
            name: entity.name,
            isCurrentUser: entity.isCurrentUser,
            avatarColorHex: entity.avatarColorHex
        )
    }

    static func toDomain(_ entity: SplitShareEntity) -> SplitShare {
        SplitShare(
            id: entity.id,
            memberId: entity.memberId,
            amount: entity.amount,
            percentage: entity.percentage,
            sharesCount: entity.sharesCount
        )
    }

    static func toDomain(_ entity: SplitExpenseEntity) -> SplitExpense {
        SplitExpense(
            id: entity.id,
            groupId: entity.groupId,
            title: entity.title,
            amount: entity.amount,
            paidByMemberId: entity.paidByMemberId,
            splitMode: SplitMode(rawValue: entity.splitModeRaw) ?? .equally,
            date: entity.date,
            notes: entity.notes,
            isSettlement: entity.isSettlement,
            shares: entity.shares.map { toDomain($0) }
        )
    }

    static func toDomain(_ entity: SplitGroupEntity) -> SplitGroup {
        let sortedMembers = entity.members
            .sorted {
                if $0.isCurrentUser != $1.isCurrentUser {
                    return $0.isCurrentUser
                }
                return $0.createdAt < $1.createdAt
            }
            .map { toDomain($0) }

        let sortedExpenses = entity.expenses
            .sorted { $0.date > $1.date }
            .map { toDomain($0) }

        return SplitGroup(
            id: entity.id,
            name: entity.name,
            categoryIcon: entity.categoryIcon,
            createdAt: entity.createdAt,
            members: sortedMembers,
            expenses: sortedExpenses
        )
    }
}
