import Foundation
import SwiftUI

enum SplitCalculationError: Error, Equatable, Sendable {
    case invalidTotalAmount
    case noMembersSelected
    case negativeInput
    case exactSumMismatch(expected: Double, actual: Double)
    case percentSumMismatch(actual: Double)
    case zeroTotalShares

    var localizedDescriptionKey: LocalizedStringKey {
        switch self {
        case .invalidTotalAmount:
            return "Amount must be greater than zero."
        case .noMembersSelected:
            return "Select at least one member."
        case .negativeInput:
            return "Split values cannot be negative."
        case .exactSumMismatch:
            return "Exact amounts must equal the total expense."
        case .percentSumMismatch:
            return "Percentages must total 100%."
        case .zeroTotalShares:
            return "Total shares must be greater than zero."
        }
    }
}

struct CalculateSplitSharesUseCase: Sendable {
    init() {}

    func calculate(
        totalAmount: Double,
        mode: SplitMode,
        memberIds: [UUID],
        inputs: [UUID: Double] = [:]
    ) throws -> [SplitShare] {
        let totalCents = Int((totalAmount * 100.0).rounded())
        guard totalCents > 0 else {
            throw SplitCalculationError.invalidTotalAmount
        }
        guard !memberIds.isEmpty else {
            throw SplitCalculationError.noMembersSelected
        }

        switch mode {
        case .equally:
            return splitEqually(totalCents: totalCents, memberIds: memberIds)

        case .exact:
            return try splitExact(totalCents: totalCents, memberIds: memberIds, inputs: inputs)

        case .percent:
            return try splitPercent(totalCents: totalCents, memberIds: memberIds, inputs: inputs)

        case .shares:
            return try splitByShares(totalCents: totalCents, memberIds: memberIds, inputs: inputs)
        }
    }

    private func splitEqually(totalCents: Int, memberIds: [UUID]) -> [SplitShare] {
        let count = memberIds.count
        let baseCents = totalCents / count
        let remainder = totalCents % count
        let equalPercentage = 100.0 / Double(count)

        return memberIds.enumerated().map { index, memberId in
            let cents = baseCents + (index < remainder ? 1 : 0)
            return SplitShare(
                memberId: memberId,
                amount: Double(cents) / 100.0,
                percentage: equalPercentage,
                sharesCount: 1
            )
        }
    }

    private func splitExact(
        totalCents: Int,
        memberIds: [UUID],
        inputs: [UUID: Double]
    ) throws -> [SplitShare] {
        var memberCents: [Int] = []
        memberCents.reserveCapacity(memberIds.count)

        for memberId in memberIds {
            let value = inputs[memberId] ?? 0
            if value < 0 {
                throw SplitCalculationError.negativeInput
            }
            memberCents.append(Int((value * 100.0).rounded()))
        }

        let actualCents = memberCents.reduce(0, +)
        guard actualCents == totalCents else {
            throw SplitCalculationError.exactSumMismatch(
                expected: Double(totalCents) / 100.0,
                actual: Double(actualCents) / 100.0
            )
        }

        return zip(memberIds, memberCents).map { memberId, cents in
            SplitShare(
                memberId: memberId,
                amount: Double(cents) / 100.0,
                percentage: totalCents > 0 ? (Double(cents) / Double(totalCents)) * 100.0 : 0,
                sharesCount: 1
            )
        }
    }

    private func splitPercent(
        totalCents: Int,
        memberIds: [UUID],
        inputs: [UUID: Double]
    ) throws -> [SplitShare] {
        var percentages: [Double] = []
        percentages.reserveCapacity(memberIds.count)

        for memberId in memberIds {
            let pct = inputs[memberId] ?? 0
            if pct < 0 {
                throw SplitCalculationError.negativeInput
            }
            percentages.append(pct)
        }

        let totalPercent = percentages.reduce(0, +)
        guard abs(totalPercent - 100.0) <= 0.01 else {
            throw SplitCalculationError.percentSumMismatch(actual: totalPercent)
        }

        let allocatedCents = distributeProportionally(totalCents: totalCents, weights: percentages)
        return zip(memberIds, zip(allocatedCents, percentages)).map { memberId, pair in
            let (cents, pct) = pair
            return SplitShare(
                memberId: memberId,
                amount: Double(cents) / 100.0,
                percentage: pct,
                sharesCount: 1
            )
        }
    }

    private func splitByShares(
        totalCents: Int,
        memberIds: [UUID],
        inputs: [UUID: Double]
    ) throws -> [SplitShare] {
        var weights: [Double] = []
        weights.reserveCapacity(memberIds.count)

        for memberId in memberIds {
            let weight = inputs[memberId] ?? 0
            if weight < 0 {
                throw SplitCalculationError.negativeInput
            }
            weights.append(weight)
        }

        let totalWeight = weights.reduce(0, +)
        guard totalWeight > 0 else {
            throw SplitCalculationError.zeroTotalShares
        }

        let allocatedCents = distributeProportionally(totalCents: totalCents, weights: weights)
        return zip(memberIds, zip(allocatedCents, weights)).map { memberId, pair in
            let (cents, weight) = pair
            return SplitShare(
                memberId: memberId,
                amount: Double(cents) / 100.0,
                percentage: (weight / totalWeight) * 100.0,
                sharesCount: weight
            )
        }
    }

    /// Hamilton (largest remainder) allocation in integer cents so sum always equals `totalCents`.
    private func distributeProportionally(totalCents: Int, weights: [Double]) -> [Int] {
        let totalWeight = weights.reduce(0, +)
        guard totalWeight > 0 else { return Array(repeating: 0, count: weights.count) }

        var floors: [Int] = []
        var remainders: [(index: Int, fraction: Double)] = []
        floors.reserveCapacity(weights.count)
        remainders.reserveCapacity(weights.count)

        for (index, weight) in weights.enumerated() {
            let exact = Double(totalCents) * (weight / totalWeight)
            let floored = Int(floor(exact + 1e-9))
            floors.append(floored)
            remainders.append((index: index, fraction: exact - Double(floored)))
        }

        let leftover = totalCents - floors.reduce(0, +)
        if leftover > 0 {
            let sorted = remainders.sorted { lhs, rhs in
                if abs(lhs.fraction - rhs.fraction) > 1e-9 {
                    return lhs.fraction > rhs.fraction
                }
                return lhs.index < rhs.index
            }
            for i in 0..<min(leftover, sorted.count) {
                floors[sorted[i].index] += 1
            }
        }

        return floors
    }
}
