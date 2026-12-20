# Expense Tracker & Splitwise (iOS)

A native iOS personal finance, telemetry, and group bill-splitting application built with **SwiftUI**, **Liquid Glass**, **SwiftData**, and **Swift Charts** using Clean Architecture + `@Observable` MVVM.

---

## Screenshots

| Light Mode (Liquid Glass) | Dark Mode (Liquid Glass) |
| :---: | :---: |
| ![Dashboard Light](docs/screenshots/dashboard-light.png) | ![Dashboard Dark](docs/screenshots/dashboard-dark.png) |

---

## Highlights

- **Liquid Glass Design (iOS 26+)**: Uses `.glassEffect()`, `GlassEffectContainer`, adaptive `.ultraThinMaterial` fallbacks, `.sidebarAdaptable` iPadOS navigation, and Light / Dark / Tinted app icons.
- **Zero-Seed Fresh Install**: Launches completely clean (`0` accounts, transactions, budgets, goals, subscriptions, and Splitwise groups). Automatically creates a `"Main Wallet"` (`0.00` balance) only when the user logs a transaction or pays a subscription without an existing account.
- **Quantum Splash & 4-Page Onboarding**: Animated orbital splash screen handing off to an interactive 4-page onboarding flow (name, currency, Light/Dark/System theme, dynamic accent toggle) that can be replayed anytime from Settings.
- **Home Dashboard**: Net balance hero card with `.monospacedDigit()`, Financial IQ gauge (`0–99`, empty track at `0`), Income / Expense / Split Net glass pills, account carousel, 7-Day Spend Pulse chart, budget alerts, upcoming bills, and a floating quick-action dock.
- **Activity Ledger**: Full search across title, merchant, tags, and notes; multi-dimensional filters (type, account, category); date-grouped rows; add/edit sheet with recurring toggle and optional Splitwise group linking; swipe-to-delete with Undo toast.
- **Analytics & CSV Export**: Period switcher (`This Month`, `Last Month`, `Last 30 Days`), net cash flow, savings rate, daily burn rate, projected monthly spend, tap-to-inspect `SectorMark` donut chart, 7-day velocity chart, payment breakdown, and RFC 4180 CSV export via `ShareLink`.
- **Splitwise Hub & Group Detail**: Net summary (`Owed to You`, `You Owe`, `Net Balance`), group and member management, 4-mode bill splitting (`Equally`, `Exact`, `Percent %`, `Shares`) with cent-accurate allocation and live validation, minimum-transfer greedy debt simplification, and 1-tap `Settle Up` with optional personal account sync.
- **Financial Vault**: Monthly category budgets with threshold alerts, savings goals with target dates and `+100` quick boost, and subscriptions with active toggles and 1-tap `Pay & Log Now`.
- **Localized in 6 Languages**: English (`en`), Hindi (`hi`), Kannada (`kn`), French (`fr`), German (`de`), and Simplified Chinese (`zh-Hans`) via `Localizable.xcstrings`.

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| UI & Design System | SwiftUI, Liquid Glass (`.glassEffect`, `GlassEffectContainer`), SF Symbols |
| Charts & Telemetry | Swift Charts (`SectorMark`, `LineMark`, `AreaMark`), SwiftUI `Canvas` |
| Persistence | SwiftData (`@Model`, `ModelContainer`, cascade relationships) |
| Preferences | `UserDefaults` via `UserDefaultsPreferencesRepository` |
| State & Concurrency | `@Observable` (Observation), Swift `async/await` |
| Architecture | Clean Architecture (`App/`, `Domain/`, `Data/`, `UI/`) + Protocol DI (`@Environment`) |
| Localization | Xcode String Catalog (`Localizable.xcstrings`) |
| Testing | Swift Testing (`@Test`, `#expect`) |
| CI / CD | GitHub Actions (`.github/workflows/iOS_CI.yml`) + `ExportOptions.plist` |

---

## Project Configuration

| Setting | Value |
| :--- | :--- |
| Bundle Identifier | `com.three.tech.expencetracker` |
| Version | `1.0.0` (Build `1`) |
| Minimum Deployment Target | iOS `26.0` |
| Xcode Project | `Expense Tracker.xcodeproj` |
| Scheme | `Expense Tracker` |

---

## Project Structure

```text
Expense Tracker/
├── App/
│   ├── ExpenseTrackerApp.swift
│   └── AppContainer.swift
├── Domain/
│   ├── Models/
│   │   ├── ExpenseModels.swift
│   │   └── SplitwiseModels.swift
│   ├── Repositories/
│   │   └── Repositories.swift
│   └── UseCases/
│       ├── DebtSimplifierUseCase.swift
│       ├── CalculateSplitSharesUseCase.swift
│       ├── ComputeFinancialInsightsUseCase.swift
│       └── ExportTransactionsCsvUseCase.swift
├── Data/
│   ├── SwiftData/
│   │   ├── Entities.swift
│   │   └── Mappers.swift
│   └── Repositories/
│       ├── SwiftDataExpenseRepository.swift
│       ├── SwiftDataSplitwiseRepository.swift
│       └── UserDefaultsPreferencesRepository.swift
├── UI/
│   ├── Theme/
│   │   ├── FinTechTheme.swift
│   │   └── Formatters.swift
│   ├── Components/
│   │   ├── GlassBentoCard.swift
│   │   ├── HealthScoreGauge.swift
│   │   ├── SpendPulseChart.swift
│   │   ├── InteractiveDonutChart.swift
│   │   └── TransactionRowView.swift
│   ├── Navigation/
│   │   └── MainTabView.swift
│   └── Screens/
│       ├── Splash/QuantumSplashView.swift
│       ├── Onboarding/{OnboardingView,OnboardingViewModel}.swift
│       ├── Dashboard/{DashboardView,DashboardViewModel}.swift
│       ├── Transactions/{TransactionsView,AddEditTransactionSheet,TransactionsViewModel}.swift
│       ├── Analytics/{AnalyticsView,AnalyticsViewModel}.swift
│       ├── Splitwise/{SplitwiseView,GroupDetailView,SplitwiseViewModels}.swift
│       ├── Vault/{VaultView,VaultViewModel}.swift
│       └── Settings/{SettingsSheet,SettingsViewModel}.swift
└── Resources/
    ├── Assets.xcassets/
    └── Localizable.xcstrings
Expense TrackerTests/
├── DebtSimplifierTests.swift
├── CalculateSplitSharesTests.swift
└── ComputeFinancialInsightsTests.swift
```

---

## Getting Started

### Prerequisites

- macOS with **Xcode 26** (or latest Xcode supporting iOS 26 SDK)
- iOS 26+ Simulator or physical iOS device

### Run Locally

1. Clone the repository:
   ```bash
   git clone <your-repo-url>
   cd "Expense Tracker"
   ```
2. Open the Xcode project:
   ```bash
   open "Expense Tracker.xcodeproj"
   ```
3. Select the **Expense Tracker** scheme and an iOS Simulator (e.g., iPhone 17 / iPhone 18 Pro), then press **Cmd + R** to build and run.

### Run Unit Tests

Run via Xcode (**Cmd + U**) or from the command line:

```bash
xcodebuild test \
  -project "Expense Tracker.xcodeproj" \
  -scheme "Expense Tracker" \
  -destination "platform=iOS Simulator,name=iPhone 18 Pro" \
  -only-testing:"Expense TrackerTests" \
  CODE_SIGNING_ALLOWED=NO
```

The test suite covers:
- `DebtSimplifierTests`: multi-member greedy debt simplification, zero-sum balance checks, and settlement clearing.
- `CalculateSplitSharesTests`: cent-accurate rounding for `Equally`, `Exact`, `Percent %`, and `Shares` split modes + validation errors.
- `ComputeFinancialInsightsTests`: zero-state metrics, cash flow & burn-rate insights, RFC 4180 CSV escaping, empty fresh-install persistence, and atomic `Main Wallet` balance updates.

---

## CI / CD & App Store Export

GitHub Actions (`.github/workflows/iOS_CI.yml`) runs unit tests on every push and pull request (`macos-15`) and performs an unsigned Release build check by default.

To enable signed IPA archiving and GitHub Releases on `main` / `v*` tags:
1. Update `teamID` and `provisioningProfiles` in `ExportOptions.plist`.
2. Add the following repository secrets in GitHub:
   - `IOS_BUILD_CERT_BASE64`
   - `IOS_P12_PASSWORD`
   - `IOS_PROVISIONING_PROFILE_BASE64`
   - `IOS_KEYCHAIN_PASSWORD`
