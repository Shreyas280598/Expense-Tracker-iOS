import Foundation
import Testing
@testable import Expense_Tracker

@MainActor
struct CalculateSplitSharesTests {
    private let calculator = CalculateSplitSharesUseCase()

    @Test func equallySplitDistributesRemainderCentsToFirstMembers() throws {
        let m1 = UUID()
        let m2 = UUID()
        let m3 = UUID()

        let shares = try calculator.calculate(
            totalAmount: 10.00,
            mode: .equally,
            memberIds: [m1, m2, m3]
        )

        #expect(shares.count == 3)
        #expect(DebtSimplifierUseCase.toCents(shares[0].amount) == 334)
        #expect(DebtSimplifierUseCase.toCents(shares[1].amount) == 333)
        #expect(DebtSimplifierUseCase.toCents(shares[2].amount) == 333)
        let totalCents = shares.reduce(0) { $0 + DebtSimplifierUseCase.toCents($1.amount) }
        #expect(totalCents == 1000)
    }

    @Test func exactSplitValidatesTotalAndThrowsOnMismatch() throws {
        let m1 = UUID()
        let m2 = UUID()

        let validShares = try calculator.calculate(
            totalAmount: 50.00,
            mode: .exact,
            memberIds: [m1, m2],
            inputs: [m1: 18.25, m2: 31.75]
        )
        #expect(DebtSimplifierUseCase.toCents(validShares[0].amount) == 1825)
        #expect(DebtSimplifierUseCase.toCents(validShares[1].amount) == 3175)

        #expect(throws: SplitCalculationError.exactSumMismatch(expected: 50.00, actual: 45.00)) {
            try calculator.calculate(
                totalAmount: 50.00,
                mode: .exact,
                memberIds: [m1, m2],
                inputs: [m1: 20.00, m2: 25.00]
            )
        }
    }

    @Test func percentSplitRequiresHundredPercentAndPreservesCentSum() throws {
        let m1 = UUID()
        let m2 = UUID()
        let m3 = UUID()

        let shares = try calculator.calculate(
            totalAmount: 10.00,
            mode: .percent,
            memberIds: [m1, m2, m3],
            inputs: [m1: 33.33, m2: 33.33, m3: 33.34]
        )
        let totalCents = shares.reduce(0) { $0 + DebtSimplifierUseCase.toCents($1.amount) }
        #expect(totalCents == 1000)

        #expect(throws: SplitCalculationError.percentSumMismatch(actual: 90.0)) {
            try calculator.calculate(
                totalAmount: 100.00,
                mode: .percent,
                memberIds: [m1, m2],
                inputs: [m1: 40.0, m2: 50.0]
            )
        }
    }

    @Test func sharesSplitDistributesProportionallyWithCentAccuracy() throws {
        let m1 = UUID()
        let m2 = UUID()

        let shares = try calculator.calculate(
            totalAmount: 100.00,
            mode: .shares,
            memberIds: [m1, m2],
            inputs: [m1: 1, m2: 2]
        )

        #expect(DebtSimplifierUseCase.toCents(shares[0].amount) == 3333)
        #expect(DebtSimplifierUseCase.toCents(shares[1].amount) == 6667)
        let totalCents = shares.reduce(0) { $0 + DebtSimplifierUseCase.toCents($1.amount) }
        #expect(totalCents == 10000)

        #expect(throws: SplitCalculationError.zeroTotalShares) {
            try calculator.calculate(
                totalAmount: 50.00,
                mode: .shares,
                memberIds: [m1, m2],
                inputs: [m1: 0, m2: 0]
            )
        }
    }
}
