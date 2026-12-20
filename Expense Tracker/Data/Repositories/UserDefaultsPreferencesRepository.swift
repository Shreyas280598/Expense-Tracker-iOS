import Foundation

@MainActor
final class UserDefaultsPreferencesRepository: PreferencesRepositoryProtocol {
    enum Keys {
        static let displayName = "prefs.displayName"
        static let currencySymbol = "prefs.currencySymbol"
        static let currencyCode = "prefs.currencyCode"
        static let monthlyIncomeTarget = "prefs.monthlyIncomeTarget"
        static let themeMode = "prefs.themeMode"
        static let dynamicAccentEnabled = "prefs.dynamicAccentEnabled"
        static let hasCompletedOnboarding = "prefs.hasCompletedOnboarding"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadPreferences() -> UserPreferences {
        let themeRaw = defaults.string(forKey: Keys.themeMode) ?? AppThemeMode.system.rawValue
        let hasDynamicKey = defaults.object(forKey: Keys.dynamicAccentEnabled) != nil

        return UserPreferences(
            displayName: defaults.string(forKey: Keys.displayName) ?? "",
            currencySymbol: defaults.string(forKey: Keys.currencySymbol) ?? "$",
            currencyCode: defaults.string(forKey: Keys.currencyCode) ?? "USD",
            monthlyIncomeTarget: defaults.double(forKey: Keys.monthlyIncomeTarget),
            themeMode: AppThemeMode(rawValue: themeRaw) ?? .system,
            dynamicAccentEnabled: hasDynamicKey ? defaults.bool(forKey: Keys.dynamicAccentEnabled) : true,
            hasCompletedOnboarding: defaults.bool(forKey: Keys.hasCompletedOnboarding)
        )
    }

    func savePreferences(_ preferences: UserPreferences) {
        defaults.set(preferences.displayName, forKey: Keys.displayName)
        defaults.set(preferences.currencySymbol, forKey: Keys.currencySymbol)
        defaults.set(preferences.currencyCode, forKey: Keys.currencyCode)
        defaults.set(preferences.monthlyIncomeTarget, forKey: Keys.monthlyIncomeTarget)
        defaults.set(preferences.themeMode.rawValue, forKey: Keys.themeMode)
        defaults.set(preferences.dynamicAccentEnabled, forKey: Keys.dynamicAccentEnabled)
        defaults.set(preferences.hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding)
    }

    func resetPreferences() {
        defaults.removeObject(forKey: Keys.displayName)
        defaults.removeObject(forKey: Keys.currencySymbol)
        defaults.removeObject(forKey: Keys.currencyCode)
        defaults.removeObject(forKey: Keys.monthlyIncomeTarget)
        defaults.removeObject(forKey: Keys.themeMode)
        defaults.removeObject(forKey: Keys.dynamicAccentEnabled)
        defaults.removeObject(forKey: Keys.hasCompletedOnboarding)
    }
}
