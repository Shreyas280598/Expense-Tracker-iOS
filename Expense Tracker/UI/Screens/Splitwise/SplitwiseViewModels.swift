import Foundation
import Observation
import SwiftUI

@MainActor
@Observable
final class SplitwiseViewModel {
    var groups: [SplitGroup] = []
    var summary: SplitwiseSummary = .empty
    var errorMessage: String?

    func load(using container: any AppContainerProtocol) async {
        do {
            let loaded = try await container.splitwiseRepository.fetchGroups()
            self.groups = loaded
            self.summary = container.debtSimplifier.computeSummary(for: loaded)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func createGroup(
        name: String,
        categoryIcon: String,
        memberNames: [String],
        using container: any AppContainerProtocol
    ) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        do {
            let currentUserName = container.appState.preferences.displayName.isEmpty
                ? "You"
                : container.appState.preferences.displayName

            _ = try await container.splitwiseRepository.createGroup(
                name: trimmed,
                categoryIcon: categoryIcon,
                memberNames: memberNames,
                currentUserName: currentUserName
            )
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteGroup(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.splitwiseRepository.deleteGroup(id: id)
            container.appState.notifyDataChanged()
            await load(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}

@MainActor
@Observable
final class GroupDetailViewModel {
    var group: SplitGroup
    var memberBalances: [MemberBalance] = []
    var settlements: [SettlementTransfer] = []
    var accounts: [Account] = []
    var errorMessage: String?

    init(group: SplitGroup) {
        self.group = group
    }

    func refresh(using container: any AppContainerProtocol) async {
        do {
            if let updated = try await container.splitwiseRepository.fetchGroup(id: group.id) {
                self.group = updated
            }
            self.accounts = try await container.expenseRepository.fetchAccounts()
            self.memberBalances = container.debtSimplifier.computeMemberBalances(for: group)
            self.settlements = container.debtSimplifier.simplifyDebts(for: group)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func addMember(name: String, using container: any AppContainerProtocol) async {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        do {
            try await container.splitwiseRepository.addMember(to: group.id, name: trimmed)
            container.appState.notifyDataChanged()
            await refresh(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func removeMember(memberId: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.splitwiseRepository.removeMember(memberId: memberId, from: group.id)
            container.appState.notifyDataChanged()
            await refresh(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func addExpense(
        title: String,
        amount: Double,
        paidByMemberId: UUID,
        mode: SplitMode,
        shares: [SplitShare],
        notes: String,
        using container: any AppContainerProtocol
    ) async {
        let expense = SplitExpense(
            groupId: group.id,
            title: title,
            amount: amount,
            paidByMemberId: paidByMemberId,
            splitMode: mode,
            date: Date(),
            notes: notes,
            isSettlement: false,
            shares: shares
        )

        do {
            try await container.splitwiseRepository.addExpense(expense, to: group.id)
            container.appState.notifyDataChanged()
            await refresh(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func deleteExpense(id: UUID, using container: any AppContainerProtocol) async {
        do {
            try await container.splitwiseRepository.deleteExpense(id: id, from: group.id)
            container.appState.notifyDataChanged()
            await refresh(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }

    func settleUp(
        transfer: SettlementTransfer,
        syncToPersonalAccount: Bool,
        selectedAccountId: UUID?,
        using container: any AppContainerProtocol
    ) async {
        do {
            try await container.splitwiseRepository.settleUp(groupId: group.id, transfer: transfer)

            if syncToPersonalAccount {
                let currentUserIds = Set(group.members.filter(\.isCurrentUser).map(\.id))
                let isUserPaying = currentUserIds.contains(transfer.fromMemberId)
                let isUserReceiving = currentUserIds.contains(transfer.toMemberId)

                if isUserPaying || isUserReceiving {
                    let targetAccountId: UUID
                    if let selectedAccountId {
                        targetAccountId = selectedAccountId
                    } else {
                        let wallet = try await container.expenseRepository.ensureMainWalletIfEmpty(
                            currencyCode: container.appState.preferences.currencyCode
                        )
                        targetAccountId = wallet.id
                    }

                    let tx = Transaction(
                        title: isUserPaying
                            ? "Settled with \(transfer.toMemberName)"
                            : "Settlement from \(transfer.fromMemberName)",
                        amount: transfer.amount,
                        type: isUserPaying ? .expense : .income,
                        category: isUserPaying ? .other : .refund,
                        accountId: targetAccountId,
                        date: Date(),
                        merchant: group.name,
                        notes: "Splitwise 1-tap settlement",
                        tags: ["splitwise", "settlement"],
                        paymentMethod: PaymentMethod.upi.rawValue,
                        splitGroupId: group.id
                    )

                    try await container.expenseRepository.addTransaction(
                        tx,
                        defaultCurrencyCode: container.appState.preferences.currencyCode
                    )
                }
            }

            container.appState.notifyDataChanged()
            await refresh(using: container)
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
