import Foundation
import SwiftData

@MainActor
final class SwiftDataSplitwiseRepository: SplitwiseRepositoryProtocol {
    private let context: ModelContext

    private let avatarPalette = [
        "#10B981", "#06B6D4", "#6366F1", "#EC4899", "#F59E0B", "#8B5CF6"
    ]

    init(context: ModelContext) {
        self.context = context
    }

    func fetchGroups() async throws -> [SplitGroup] {
        let descriptor = FetchDescriptor<SplitGroupEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor).map(EntityMapper.toDomain)
    }

    func fetchGroup(id: UUID) async throws -> SplitGroup? {
        try findGroupEntity(id: id).map(EntityMapper.toDomain)
    }

    func createGroup(
        name: String,
        categoryIcon: String,
        memberNames: [String],
        currentUserName: String
    ) async throws -> SplitGroup {
        let groupEntity = SplitGroupEntity(
            id: UUID(),
            name: name,
            categoryIcon: categoryIcon,
            createdAt: Date()
        )
        context.insert(groupEntity)

        let youName = currentUserName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "You" : currentUserName
        let currentUser = SplitMemberEntity(
            id: UUID(),
            name: youName,
            isCurrentUser: true,
            avatarColorHex: avatarPalette[0],
            createdAt: Date(),
            group: groupEntity
        )
        groupEntity.members.append(currentUser)

        let cleanedNames = memberNames
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for (index, memberName) in cleanedNames.enumerated() {
            let member = SplitMemberEntity(
                id: UUID(),
                name: memberName,
                isCurrentUser: false,
                avatarColorHex: avatarPalette[(index + 1) % avatarPalette.count],
                createdAt: Date().addingTimeInterval(Double(index + 1) * 0.01),
                group: groupEntity
            )
            groupEntity.members.append(member)
        }

        try context.save()
        return EntityMapper.toDomain(groupEntity)
    }

    func deleteGroup(id: UUID) async throws {
        if let entity = try findGroupEntity(id: id) {
            context.delete(entity)
            try context.save()
        }
    }

    func addMember(to groupId: UUID, name: String) async throws {
        guard let groupEntity = try findGroupEntity(id: groupId) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let color = avatarPalette[groupEntity.members.count % avatarPalette.count]
        let member = SplitMemberEntity(
            id: UUID(),
            name: trimmed,
            isCurrentUser: false,
            avatarColorHex: color,
            createdAt: Date(),
            group: groupEntity
        )
        groupEntity.members.append(member)
        try context.save()
    }

    func removeMember(memberId: UUID, from groupId: UUID) async throws {
        guard let groupEntity = try findGroupEntity(id: groupId) else { return }
        if let index = groupEntity.members.firstIndex(where: { $0.id == memberId && !$0.isCurrentUser }) {
            let member = groupEntity.members.remove(at: index)
            context.delete(member)
            try context.save()
        }
    }

    func addExpense(_ expense: SplitExpense, to groupId: UUID) async throws {
        guard let groupEntity = try findGroupEntity(id: groupId) else { return }
        let expenseEntity = SplitExpenseEntity(
            id: expense.id,
            groupId: groupId,
            title: expense.title,
            amount: expense.amount,
            paidByMemberId: expense.paidByMemberId,
            splitModeRaw: expense.splitMode.rawValue,
            date: expense.date,
            notes: expense.notes,
            isSettlement: expense.isSettlement,
            group: groupEntity
        )

        for share in expense.shares {
            let shareEntity = SplitShareEntity(
                id: share.id,
                memberId: share.memberId,
                amount: share.amount,
                percentage: share.percentage,
                sharesCount: share.sharesCount,
                expense: expenseEntity
            )
            expenseEntity.shares.append(shareEntity)
        }

        groupEntity.expenses.append(expenseEntity)
        try context.save()
    }

    func deleteExpense(id: UUID, from groupId: UUID) async throws {
        guard let groupEntity = try findGroupEntity(id: groupId) else { return }
        if let index = groupEntity.expenses.firstIndex(where: { $0.id == id }) {
            let entity = groupEntity.expenses.remove(at: index)
            context.delete(entity)
            try context.save()
        }
    }

    func settleUp(groupId: UUID, transfer: SettlementTransfer) async throws {
        let settlementExpense = SplitExpense(
            groupId: groupId,
            title: "Settlement: \(transfer.fromMemberName) → \(transfer.toMemberName)",
            amount: transfer.amount,
            paidByMemberId: transfer.fromMemberId,
            splitMode: .exact,
            date: Date(),
            notes: "Settled in 1 tap",
            isSettlement: true,
            shares: [
                SplitShare(
                    memberId: transfer.toMemberId,
                    amount: transfer.amount,
                    percentage: 100.0,
                    sharesCount: 1
                )
            ]
        )
        try await addExpense(settlementExpense, to: groupId)
    }

    func clearAllGroups() async throws {
        try context.delete(model: SplitShareEntity.self)
        try context.delete(model: SplitExpenseEntity.self)
        try context.delete(model: SplitMemberEntity.self)
        try context.delete(model: SplitGroupEntity.self)
        try context.save()
    }

    private func findGroupEntity(id: UUID) throws -> SplitGroupEntity? {
        let descriptor = FetchDescriptor<SplitGroupEntity>(predicate: #Predicate { $0.id == id })
        return try context.fetch(descriptor).first
    }
}
