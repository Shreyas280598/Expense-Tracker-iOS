import SwiftUI

struct SplitwiseView: View {
    @Environment(\.appContainer) private var container
    @Environment(\.colorScheme) private var colorScheme
    @State private var viewModel = SplitwiseViewModel()
    @State private var showCreateGroup = false

    private var currencySymbol: String {
        container?.appState.preferences.currencySymbol ?? "$"
    }

    private var dynamicAccent: Bool {
        container?.appState.preferences.dynamicAccentEnabled ?? true
    }

    var body: some View {
        NavigationStack {
            ZStack {
                FinTechTheme.ambientBackground(colorScheme: colorScheme, dynamicEnabled: dynamicAccent)

                ScrollView {
                    VStack(spacing: 16) {
                        summaryHeroCard

                        if viewModel.groups.isEmpty {
                            GlassBentoCard {
                                VStack(spacing: 12) {
                                    Image(systemName: "person.2.circle")
                                        .font(.system(size: 42))
                                        .foregroundStyle(.secondary)
                                    Text("No Splitwise Groups Yet")
                                        .font(.headline)
                                    Text("Create a group for trips, roommates, or dinners to split bills across 4 modes.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button("Create Group") {
                                        showCreateGroup = true
                                    }
                                    .adaptiveGlassButton(prominent: true)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                            }
                        } else {
                            VStack(spacing: 12) {
                                ForEach(viewModel.groups) { group in
                                    NavigationLink {
                                        GroupDetailView(group: group)
                                    } label: {
                                        groupCard(group)
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button(role: .destructive) {
                                            guard let container else { return }
                                            Task {
                                                await viewModel.deleteGroup(id: group.id, using: container)
                                            }
                                        } label: {
                                            Label("Delete Group", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationTitle("Splitwise")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showCreateGroup = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showCreateGroup) {
                CreateSplitGroupSheet { name, icon, members in
                    guard let container else { return }
                    Task {
                        await viewModel.createGroup(
                            name: name,
                            categoryIcon: icon,
                            memberNames: members,
                            using: container
                        )
                    }
                }
            }
            .task(id: container?.appState.dataVersion) {
                guard let container else { return }
                await viewModel.load(using: container)
            }
        }
    }

    private var summaryHeroCard: some View {
        GlassBentoCard(tint: FinTechTheme.indigo.opacity(0.08)) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Net Split Balance")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(
                            AppFormatters.currency(
                                viewModel.summary.netBalance,
                                symbol: currencySymbol,
                                showSign: true
                            )
                        )
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(
                            viewModel.summary.netBalance > 0
                            ? FinTechTheme.emerald
                            : (viewModel.summary.netBalance < 0 ? FinTechTheme.rose : .primary)
                        )
                    }
                    Spacer()
                    Image(systemName: "person.2.wave.2.fill")
                        .font(.title2)
                        .foregroundStyle(FinTechTheme.indigo)
                }

                AdaptiveGlassContainer(spacing: 10) {
                    HStack(spacing: 10) {
                        summaryPill(
                            title: "Owed to You",
                            value: AppFormatters.currency(viewModel.summary.owedToYou, symbol: currencySymbol),
                            color: FinTechTheme.emerald
                        )
                        summaryPill(
                            title: "You Owe",
                            value: AppFormatters.currency(viewModel.summary.youOwe, symbol: currencySymbol),
                            color: FinTechTheme.rose
                        )
                    }
                }
            }
        }
    }

    private func summaryPill(title: LocalizedStringKey, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.bold())
                .monospacedDigit()
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .adaptiveGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous), tint: color.opacity(0.12))
    }

    private func groupCard(_ group: SplitGroup) -> some View {
        let balances = container?.debtSimplifier.computeMemberBalances(for: group) ?? []
        let myBalance = balances.first(where: \.isCurrentUser)?.netAmount ?? 0

        return GlassBentoCard(interactive: true) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(FinTechTheme.indigo.opacity(0.16))
                        .frame(width: 48, height: 48)
                    Image(systemName: group.categoryIcon)
                        .font(.title3)
                        .foregroundStyle(FinTechTheme.indigo)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(.headline)
                    Text("\(group.members.count) members · \(group.expenses.count) bills")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if abs(myBalance) < 0.01 {
                        Text("Settled")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    } else {
                        Text(myBalance > 0 ? "Owed to you" : "You owe")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(AppFormatters.currency(abs(myBalance), symbol: currencySymbol))
                            .font(.subheadline.bold())
                            .monospacedDigit()
                            .foregroundStyle(myBalance > 0 ? FinTechTheme.emerald : FinTechTheme.rose)
                    }
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

struct CreateSplitGroupSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onCreate: (String, String, [String]) -> Void

    @State private var groupName: String = ""
    @State private var selectedIcon: String = "airplane"
    @State private var memberNameInput: String = ""
    @State private var members: [String] = []

    private let iconOptions = [
        "airplane", "house.fill", "fork.knife", "car.fill", "party.popper.fill", "person.2.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Group Info") {
                    TextField("Group Name (e.g., Goa Trip)", text: $groupName)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(iconOptions, id: \.self) { icon in
                                Button {
                                    selectedIcon = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.title3)
                                        .frame(width: 44, height: 44)
                                        .background(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(selectedIcon == icon ? FinTechTheme.indigo.opacity(0.22) : Color.secondary.opacity(0.1))
                                        )
                                        .foregroundStyle(selectedIcon == icon ? FinTechTheme.indigo : .primary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Members (You are included automatically)") {
                    HStack {
                        TextField("Add member name", text: $memberNameInput)
                        Button("Add") {
                            let trimmed = memberNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                members.append(trimmed)
                                memberNameInput = ""
                            }
                        }
                        .disabled(memberNameInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }

                    ForEach(Array(members.enumerated()), id: \.offset) { index, member in
                        HStack {
                            Image(systemName: "person.fill")
                                .foregroundStyle(.secondary)
                            Text(member)
                            Spacer()
                            Button(role: .destructive) {
                                members.remove(at: index)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        onCreate(groupName, selectedIcon, members)
                        dismiss()
                    }
                    .disabled(groupName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
