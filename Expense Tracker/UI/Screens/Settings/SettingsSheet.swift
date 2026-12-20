import SwiftUI

struct SettingsSheet: View {
    @Environment(\.appContainer) private var container
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: SettingsViewModel
    @State private var showClearConfirmation = false

    init(preferences: UserPreferences) {
        _viewModel = State(initialValue: SettingsViewModel(preferences: preferences))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile & Currency") {
                    TextField("Display Name", text: $viewModel.displayName)

                    Picker("Currency", selection: $viewModel.currencyOption) {
                        ForEach(CurrencyOption.allCases) { option in
                            Text(option.displayName).tag(option)
                        }
                    }

                    HStack {
                        Text("Monthly Income Target")
                        Spacer()
                        TextField("0", text: $viewModel.monthlyIncomeTargetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 110)
                            .monospacedDigit()
                    }
                }

                Section("Appearance") {
                    Picker("Theme", selection: $viewModel.themeMode) {
                        ForEach(AppThemeMode.allCases) { mode in
                            Text(mode.localizedTitle).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    Toggle("Dynamic Accent", isOn: $viewModel.dynamicAccentEnabled)
                }

                Section("Experience & Data") {
                    Button {
                        guard let container else { return }
                        viewModel.save(using: container)
                        viewModel.replayOnboarding(using: container)
                        dismiss()
                    } label: {
                        Label("Replay Onboarding", systemImage: "sparkles.rectangle.stack")
                    }

                    Button(role: .destructive) {
                        showClearConfirmation = true
                    } label: {
                        Label("Clear All Data", systemImage: "trash")
                    }
                }

                Section {
                    LabeledContent("Version", value: "1.0.0 (1)")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let container {
                            viewModel.save(using: container)
                        }
                        dismiss()
                    }
                }
            }
            .alert("Clear All Financial Data?", isPresented: $showClearConfirmation) {
                Button("Cancel", role: .cancel) {}
                Button("Clear Everything", role: .destructive) {
                    guard let container else { return }
                    Task {
                        await viewModel.clearAllData(using: container)
                        dismiss()
                    }
                }
            } message: {
                Text("This permanently deletes all accounts, transactions, budgets, goals, subscriptions, and Splitwise groups.")
            }
        }
    }
}
