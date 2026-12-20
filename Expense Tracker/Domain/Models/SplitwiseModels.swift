import Foundation
import SwiftUI

enum SplitMode: String, Codable, CaseIterable, Identifiable, Sendable {
    case equally
    case exact
    case percent
    case shares

    var id: String { rawValue }

    var localizedTitle: LocalizedStringKey {
        switch self {
        case .equally: return "Equally"
        case .exact: return "Exact"
        case .percent: return "Percent %"
        case .shares: return "Shares"
        }
    }

    var systemImage: String {
        switch self {
        case .equally: return "equal.circle.fill"
        case .exact: return "number.circle.fill"
        case .percent: return "percent"
        case .shares: return "chart.pie.fill"
        }
    }
}

struct SplitMember: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var isCurrentUser: Bool
    var avatarColorHex: String

    init(
        id: UUID = UUID(),
        name: String,
        isCurrentUser: Bool = false,
        avatarColorHex: String = "#10B981"
    ) {
        self.id = id
        self.name = name
        self.isCurrentUser = isCurrentUser
        self.avatarColorHex = avatarColorHex
    }
}

struct SplitShare: Identifiable, Hashable, Sendable {
    let id: UUID
    var memberId: UUID
    var amount: Double
    var percentage: Double
    var sharesCount: Double

    init(
        id: UUID = UUID(),
        memberId: UUID,
        amount: Double,
        percentage: Double = 0,
        sharesCount: Double = 1
    ) {
        self.id = id
        self.memberId = memberId
        self.amount = amount
        self.percentage = percentage
        self.sharesCount = sharesCount
    }
}

struct SplitExpense: Identifiable, Hashable, Sendable {
    let id: UUID
    var groupId: UUID
    var title: String
    var amount: Double
    var paidByMemberId: UUID
    var splitMode: SplitMode
    var date: Date
    var notes: String
    var isSettlement: Bool
    var shares: [SplitShare]

    init(
        id: UUID = UUID(),
        groupId: UUID,
        title: String,
        amount: Double,
        paidByMemberId: UUID,
        splitMode: SplitMode = .equally,
        date: Date = Date(),
        notes: String = "",
        isSettlement: Bool = false,
        shares: [SplitShare] = []
    ) {
        self.id = id
        self.groupId = groupId
        self.title = title
        self.amount = amount
        self.paidByMemberId = paidByMemberId
        self.splitMode = splitMode
        self.date = date
        self.notes = notes
        self.isSettlement = isSettlement
        self.shares = shares
    }
}

struct SplitGroup: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var categoryIcon: String
    var createdAt: Date
    var members: [SplitMember]
    var expenses: [SplitExpense]

    init(
        id: UUID = UUID(),
        name: String,
        categoryIcon: String = "person.2.fill",
        createdAt: Date = Date(),
        members: [SplitMember] = [],
        expenses: [SplitExpense] = []
    ) {
        self.id = id
        self.name = name
        self.categoryIcon = categoryIcon
        self.createdAt = createdAt
        self.members = members
        self.expenses = expenses
    }
}

struct SettlementTransfer: Identifiable, Hashable, Sendable {
    let id: UUID
    let fromMemberId: UUID
    let fromMemberName: String
    let toMemberId: UUID
    let toMemberName: String
    let amount: Double

    init(
        id: UUID = UUID(),
        fromMemberId: UUID,
        fromMemberName: String,
        toMemberId: UUID,
        toMemberName: String,
        amount: Double
    ) {
        self.id = id
        self.fromMemberId = fromMemberId
        self.fromMemberName = fromMemberName
        self.toMemberId = toMemberId
        self.toMemberName = toMemberName
        self.amount = amount
    }
}

struct MemberBalance: Identifiable, Hashable, Sendable {
    let id: UUID
    let memberName: String
    let isCurrentUser: Bool
    let netCents: Int

    var netAmount: Double {
        Double(netCents) / 100.0
    }
}

struct SplitwiseSummary: Equatable, Sendable {
    let owedToYou: Double
    let youOwe: Double

    var netBalance: Double {
        owedToYou - youOwe
    }

    static let empty = SplitwiseSummary(owedToYou: 0, youOwe: 0)
}
