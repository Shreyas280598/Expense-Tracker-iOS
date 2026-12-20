import SwiftData
import SwiftUI

enum AppTab: Hashable {
    case home
    case activity
    case analytics
    case splitwise
    case vault
}

struct MainTabView: View {
    @State private var selectedTab: AppTab = .home

    var body: some View {
        tabContent
            .modifier(AdaptiveSidebarTabStyleModifier())
    }

    private var tabContent: some View {
        TabView(selection: $selectedTab) {
            Tab("Home", systemImage: "house.fill", value: .home) {
                DashboardView { targetTab in
                    selectedTab = targetTab
                }
            }

            Tab("Activity", systemImage: "list.bullet.rectangle.portrait.fill", value: .activity) {
                TransactionsView()
            }

            Tab("Analytics", systemImage: "chart.pie.fill", value: .analytics) {
                AnalyticsView()
            }

            Tab("Splitwise", systemImage: "person.2.fill", value: .splitwise) {
                SplitwiseView()
            }

            Tab("Vault", systemImage: "lock.shield.fill", value: .vault) {
                VaultView()
            }
        }
    }
}

private struct AdaptiveSidebarTabStyleModifier: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *), horizontalSizeClass == .regular {
            content.tabViewStyle(.sidebarAdaptable)
        } else {
            content
        }
    }
}

private struct MainTabPreviewHost: View {
    let colorScheme: ColorScheme?
    @State private var modelContainer: ModelContainer?
    @State private var container: LiveAppContainer?

    var body: some View {
        Group {
            if let modelContainer, let container {
                MainTabView()
                    .environment(\.appContainer, container)
                    .modelContainer(modelContainer)
                    .preferredColorScheme(colorScheme)
            } else {
                ProgressView()
            }
        }
        .onAppear {
            guard modelContainer == nil else { return }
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
            if let mc = try? ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]) {
                modelContainer = mc
                container = LiveAppContainer(modelContext: mc.mainContext)
            }
        }
    }
}

#Preview("Light") {
    MainTabPreviewHost(colorScheme: .light)
}

#Preview("Dark") {
    MainTabPreviewHost(colorScheme: .dark)
}
