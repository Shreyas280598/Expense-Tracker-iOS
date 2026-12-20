import Foundation

struct DebtSimplifierUseCase: Sendable {
    init() {}

    func computeMemberBalances(for group: SplitGroup) -> [MemberBalance] {
        var netByMemberId: [UUID: Int] = [:]
        for member in group.members {
            netByMemberId[member.id] = 0
        }

        for expense in group.expenses {
            if expense.shares.isEmpty {
                let amountCents = Self.toCents(expense.amount)
                netByMemberId[expense.paidByMemberId, default: 0] += amountCents
                let memberCount = max(1, group.members.count)
                let base = amountCents / memberCount
                let remainder = amountCents % memberCount
                for (index, member) in group.members.enumerated() {
                    let share = base + (index < remainder ? 1 : 0)
                    netByMemberId[member.id, default: 0] -= share
                }
            } else {
                var shareSumCents = 0
                for share in expense.shares {
                    let shareCents = Self.toCents(share.amount)
                    shareSumCents += shareCents
                    netByMemberId[share.memberId, default: 0] -= shareCents
                }
                netByMemberId[expense.paidByMemberId, default: 0] += shareSumCents
            }
        }

        return group.members.map { member in
            MemberBalance(
                id: member.id,
                memberName: member.name,
                isCurrentUser: member.isCurrentUser,
                netCents: netByMemberId[member.id, default: 0]
            )
        }
    }

    func simplifyDebts(for group: SplitGroup) -> [SettlementTransfer] {
        let balances = computeMemberBalances(for: group)
        return simplifyBalances(balances)
    }

    func simplifyBalances(_ balances: [MemberBalance]) -> [SettlementTransfer] {
        // Greedy matching of largest creditor with largest debtor in integer cents.
        var creditors = balances
            .filter { $0.netCents > 0 }
            .map { (id: $0.id, name: $0.memberName, cents: $0.netCents) }

        var debtors = balances
            .filter { $0.netCents < 0 }
            .map { (id: $0.id, name: $0.memberName, cents: -$0.netCents) }

        var transfers: [SettlementTransfer] = []

        while !creditors.isEmpty && !debtors.isEmpty {
            creditors.sort { lhs, rhs in
                if lhs.cents != rhs.cents { return lhs.cents > rhs.cents }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            debtors.sort { lhs, rhs in
                if lhs.cents != rhs.cents { return lhs.cents > rhs.cents }
                return lhs.id.uuidString < rhs.id.uuidString
            }

            let transferCents = min(creditors[0].cents, debtors[0].cents)
            if transferCents > 0 {
                transfers.append(
                    SettlementTransfer(
                        fromMemberId: debtors[0].id,
                        fromMemberName: debtors[0].name,
                        toMemberId: creditors[0].id,
                        toMemberName: creditors[0].name,
                        amount: Double(transferCents) / 100.0
                    )
                )
            }

            creditors[0].cents -= transferCents
            debtors[0].cents -= transferCents

            if creditors[0].cents == 0 {
                creditors.removeFirst()
            }
            if debtors[0].cents == 0 {
                debtors.removeFirst()
            }
        }

        return transfers
    }

    func computeSummary(for groups: [SplitGroup]) -> SplitwiseSummary {
        var owedToYouCents = 0
        var youOweCents = 0

        for group in groups {
            let transfers = simplifyDebts(for: group)
            let currentUserIds = Set(group.members.filter(\.isCurrentUser).map(\.id))
            for transfer in transfers {
                let cents = Self.toCents(transfer.amount)
                if currentUserIds.contains(transfer.toMemberId) {
                    owedToYouCents += cents
                } else if currentUserIds.contains(transfer.fromMemberId) {
                    youOweCents += cents
                }
            }
        }

        return SplitwiseSummary(
            owedToYou: Double(owedToYouCents) / 100.0,
            youOwe: Double(youOweCents) / 100.0
        )
    }

    static func toCents(_ amount: Double) -> Int {
        Int((amount * 100.0).rounded())
    }
}
