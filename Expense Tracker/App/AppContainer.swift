import Foundation
import Observation
import SwiftData
import SwiftUI

@MainActor
@Observable
final class AppState {
    var preferences: UserPreferences
    var dataVersion: Int = 0
    var showSplash: Bool = true

    private let preferencesRepository: any PreferencesRepositoryProtocol

    init(preferencesRepository: any PreferencesRepositoryProtocol) {
        self.preferencesRepository = preferencesRepository
        self.preferences = preferencesRepository.loadPreferences()
    }

    func updatePreferences(_ transform: (inout UserPreferences) -> Void) {
        var copy = preferences
        transform(&copy)
        preferences = copy
        preferencesRepository.savePreferences(copy)
    }

    func resetPreferences() {
        preferencesRepository.resetPreferences()
        preferences = preferencesRepository.loadPreferences()
    }

    func notifyDataChanged() {
        dataVersion &+= 1
    }
}

@MainActor
protocol AppContainerProtocol: Sendable {
    var appState: AppState { get }
    var expenseRepository: any ExpenseRepositoryProtocol { get }
    var splitwiseRepository: any SplitwiseRepositoryProtocol { get }
    var preferencesRepository: any PreferencesRepositoryProtocol { get }
    var debtSimplifier: DebtSimplifierUseCase { get }
    var calculateSplitShares: CalculateSplitSharesUseCase { get }
    var computeInsights: ComputeFinancialInsightsUseCase { get }
    var exportCsv: ExportTransactionsCsvUseCase { get }
}

@MainActor
final class LiveAppContainer: AppContainerProtocol {
    let appState: AppState
    let expenseRepository: any ExpenseRepositoryProtocol
    let splitwiseRepository: any SplitwiseRepositoryProtocol
    let preferencesRepository: any PreferencesRepositoryProtocol
    let debtSimplifier = DebtSimplifierUseCase()
    let calculateSplitShares = CalculateSplitSharesUseCase()
    let computeInsights = ComputeFinancialInsightsUseCase()
    let exportCsv = ExportTransactionsCsvUseCase()

    init(modelContext: ModelContext) {
        let prefsRepo = UserDefaultsPreferencesRepository()
        self.preferencesRepository = prefsRepo
        self.appState = AppState(preferencesRepository: prefsRepo)
        self.expenseRepository = SwiftDataExpenseRepository(context: modelContext)
        self.splitwiseRepository = SwiftDataSplitwiseRepository(context: modelContext)
    }
}

private struct AppContainerEnvironmentKey: EnvironmentKey {
    static let defaultValue: (any AppContainerProtocol)? = nil
}

extension EnvironmentValues {
    var appContainer: (any AppContainerProtocol)? {
        get { self[AppContainerEnvironmentKey.self] }
        set { self[AppContainerEnvironmentKey.self] = newValue }
    }
}
