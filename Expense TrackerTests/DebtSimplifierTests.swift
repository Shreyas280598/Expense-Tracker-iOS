import Foundation
import Testing
@testable import Expense_Tracker

@MainActor
struct DebtSimplifierTests {
    private let simplifier = DebtSimplifierUseCase()

    @Test func simplifiesMultiMemberDebtsInMinimumTransfersAndSumsToZero() {
        let alice = SplitMember(name: "Alice", isCurrentUser: true)
        let bob = SplitMember(name: "Bob")
        let charlie = SplitMember(name: "Charlie")

        // Alice pays 90.00 split equally -> Alice +60, Bob -30, Charlie -30
        let dinner = SplitExpense(
            groupId: UUID(),
            title: "Dinner",
            amount: 90.00,
            paidByMemberId: alice.id,
            splitMode: .equally,
            shares: [
                SplitShare(memberId: alice.id, amount: 30.00),
                SplitShare(memberId: bob.id, amount: 30.00),
                SplitShare(memberId: charlie.id, amount: 30.00)
            ]
        )

        // Bob pays 30.00 for Charlie only -> Bob +30 (net 0), Charlie -30 (net -60)
        let taxi = SplitExpense(
            groupId: UUID(),
            title: "Taxi",
            amount: 30.00,
            paidByMemberId: bob.id,
            splitMode: .exact,
            shares: [
                SplitShare(memberId: charlie.id, amount: 30.00)
            ]
        )

        let group = SplitGroup(
            name: "Weekend",
            members: [alice, bob, charlie],
            expenses: [dinner, taxi]
        )

        let balances = simplifier.computeMemberBalances(for: group)
        let totalCents = balances.reduce(0) { $0 + $1.netCents }
        #expect(totalCents == 0)

        let transfers = simplifier.simplifyDebts(for: group)
        // Only 1 transfer needed: Charlie -> Alice $60.00
        #expect(transfers.count == 1)
        #expect(transfers[0].fromMemberId == charlie.id)
        #expect(transfers[0].toMemberId == alice.id)
        #expect(DebtSimplifierUseCase.toCents(transfers[0].amount) == 6000)
    }

    @Test func settlementExpenseClearsDebtsAndUpdatesSummary() {
        let you = SplitMember(name: "You", isCurrentUser: true)
        let sam = SplitMember(name: "Sam")
        let groupId = UUID()

        let hotel = SplitExpense(
            groupId: groupId,
            title: "Hotel",
            amount: 100.00,
            paidByMemberId: you.id,
            splitMode: .equally,
            shares: [
                SplitShare(memberId: you.id, amount: 50.00),
                SplitShare(memberId: sam.id, amount: 50.00)
            ]
        )

        let beforeGroup = SplitGroup(id: groupId, name: "Trip", members: [you, sam], expenses: [hotel])
        let beforeSummary = simplifier.computeSummary(for: [beforeGroup])
        #expect(DebtSimplifierUseCase.toCents(beforeSummary.owedToYou) == 5000)
        #expect(DebtSimplifierUseCase.toCents(beforeSummary.youOwe) == 0)

        let settlement = SplitExpense(
            groupId: groupId,
            title: "Settlement",
            amount: 50.00,
            paidByMemberId: sam.id,
            splitMode: .exact,
            isSettlement: true,
            shares: [SplitShare(memberId: you.id, amount: 50.00)]
        )

        let afterGroup = SplitGroup(id: groupId, name: "Trip", members: [you, sam], expenses: [hotel, settlement])
        let afterTransfers = simplifier.simplifyDebts(for: afterGroup)
        let afterSummary = simplifier.computeSummary(for: [afterGroup])

        #expect(afterTransfers.isEmpty)
        #expect(DebtSimplifierUseCase.toCents(afterSummary.netBalance) == 0)
    }
}
