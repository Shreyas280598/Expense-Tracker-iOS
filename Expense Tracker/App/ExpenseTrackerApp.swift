import SwiftData
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    private let modelContainer: ModelContainer
    @State private var appContainer: LiveAppContainer

    init() {
        let schema = Schema([
            AccountEntity.self,
            TransactionEntity.self,
            BudgetEntity.self,
            SavingsGoalEntity.self,
            SubscriptionEntity.self,
            SplitGroupEntity.self,
            SplitMemberEntity.self,
            SplitExpenseEntity.self,
            SplitShareEntity.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        do {
            let container = try ModelContainer(for: schema, configurations: [configuration])
            self.modelContainer = container
            _appContainer = State(initialValue: LiveAppContainer(modelContext: container.mainContext))
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootAppView(container: appContainer)
                .environment(\.appContainer, appContainer)
                .modelContainer(modelContainer)
        }
    }
}

private struct RootAppView: View {
    let container: LiveAppContainer

    var body: some View {
        let prefs = container.appState.preferences

        ZStack {
            if container.appState.showSplash {
                QuantumSplashView(dynamicAccent: prefs.dynamicAccentEnabled) {
                    container.appState.showSplash = false
                }
                .transition(.opacity)
            } else if !prefs.hasCompletedOnboarding {
                OnboardingView(initialPreferences: prefs)
                    .transition(.opacity)
            } else {
                MainTabView()
                    .transition(.opacity)
            }
        }
        .preferredColorScheme(prefs.themeMode.colorScheme)
        .tint(FinTechTheme.accentColor(dynamicEnabled: prefs.dynamicAccentEnabled))
    }
}
