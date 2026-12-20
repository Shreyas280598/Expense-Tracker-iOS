import Foundation
import Observation

@MainActor
@Observable
final class SettingsViewModel {
    var displayName: String
    var currencyOption: CurrencyOption
    var monthlyIncomeTargetText: String
    var themeMode: AppThemeMode
    var dynamicAccentEnabled: Bool

    init(preferences: UserPreferences) {
        self.displayName = preferences.displayName
        self.currencyOption = CurrencyOption(rawValue: preferences.currencySymbol) ?? .usd
        self.monthlyIncomeTargetText = preferences.monthlyIncomeTarget > 0
            ? String(format: "%.0f", preferences.monthlyIncomeTarget)
            : ""
        self.themeMode = preferences.themeMode
        self.dynamicAccentEnabled = preferences.dynamicAccentEnabled
    }

    func save(using container: any AppContainerProtocol) {
        let target = Double(monthlyIncomeTargetText.replacingOccurrences(of: ",", with: ".")) ?? 0
        container.appState.updatePreferences { prefs in
            prefs.displayName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            prefs.currencySymbol = currencyOption.symbol
            prefs.currencyCode = currencyOption.code
            prefs.monthlyIncomeTarget = max(0, target)
            prefs.themeMode = themeMode
            prefs.dynamicAccentEnabled = dynamicAccentEnabled
        }
        container.appState.notifyDataChanged()
    }

    func replayOnboarding(using container: any AppContainerProtocol) {
        container.appState.updatePreferences { prefs in
            prefs.hasCompletedOnboarding = false
        }
    }

    func clearAllData(using container: any AppContainerProtocol) async {
        try? await container.expenseRepository.clearAllData()
        try? await container.splitwiseRepository.clearAllGroups()
        container.appState.notifyDataChanged()
    }
}
