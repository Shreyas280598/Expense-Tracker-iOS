import Foundation
import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    var currentPage: Int = 0
    var displayName: String
    var selectedCurrency: CurrencyOption
    var selectedTheme: AppThemeMode
    var dynamicAccentEnabled: Bool

    init(preferences: UserPreferences) {
        self.displayName = preferences.displayName
        self.selectedCurrency = CurrencyOption(rawValue: preferences.currencySymbol) ?? .usd
        self.selectedTheme = preferences.themeMode
        self.dynamicAccentEnabled = preferences.dynamicAccentEnabled
    }

    func completeOnboarding(appState: AppState) {
        let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        appState.updatePreferences { prefs in
            prefs.displayName = trimmedName
            prefs.currencySymbol = selectedCurrency.symbol
            prefs.currencyCode = selectedCurrency.code
            prefs.themeMode = selectedTheme
            prefs.dynamicAccentEnabled = dynamicAccentEnabled
            prefs.hasCompletedOnboarding = true
        }
    }
}
