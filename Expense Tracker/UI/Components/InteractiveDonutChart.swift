import Charts
import SwiftUI

struct InteractiveDonutChart: View {
    let items: [CategoryBreakdownItem]
    let totalAmount: Double
    let currencySymbol: String
    @Binding var selectedCategory: ExpenseCategory?

    @State private var selectedAngleValue: Double?

    private var selectedItem: CategoryBreakdownItem? {
        if let selectedCategory {
            return items.first { $0.category == selectedCategory }
        }
        return nil
    }

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                if items.isEmpty {
                    Circle()
                        .stroke(Color.secondary.opacity(0.2), lineWidth: 26)
                        .frame(width: 200, height: 200)
                } else {
                    Chart(items) { item in
                        SectorMark(
                            angle: .value("Amount", item.amount),
                            innerRadius: .ratio(0.62),
                            outerRadius: selectedCategory == item.category ? .ratio(1.0) : .ratio(0.92),
                            angularInset: 2.0
                        )
                        .cornerRadius(6)
                        .foregroundStyle(Color(hex: item.category.colorHex))
                        .opacity(selectedCategory == nil || selectedCategory == item.category ? 1.0 : 0.4)
                    }
                    .chartAngleSelection(value: $selectedAngleValue)
                    .onChange(of: selectedAngleValue) { _, newValue in
                        guard let newValue else { return }
                        if let tapped = findCategory(for: newValue) {
                            withAnimation(.snappy) {
                                if selectedCategory == tapped {
                                    selectedCategory = nil
                                } else {
                                    selectedCategory = tapped
                                }
                            }
                        }
                    }
                    .frame(height: 220)
                }

                VStack(spacing: 3) {
                    if let selectedItem {
                        Image(systemName: selectedItem.category.systemImage)
                            .font(.subheadline)
                            .foregroundStyle(Color(hex: selectedItem.category.colorHex))
                        Text(selectedItem.category.localizedTitle)
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                        Text(AppFormatters.currency(selectedItem.amount, symbol: currencySymbol))
                            .font(.headline.bold())
                            .monospacedDigit()
                        Text(AppFormatters.percent(selectedItem.percentage))
                            .font(.caption2)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Total Spend")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(AppFormatters.currency(totalAmount, symbol: currencySymbol))
                            .font(.title3.bold())
                            .monospacedDigit()
                        if !items.isEmpty {
                            Text("Tap slice to inspect")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                .padding(.horizontal, 28)
            }

            if !items.isEmpty {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    ForEach(items) { item in
                        Button {
                            withAnimation(.snappy) {
                                selectedCategory = (selectedCategory == item.category) ? nil : item.category
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(Color(hex: item.category.colorHex))
                                    .frame(width: 10, height: 10)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(item.category.localizedTitle)
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                    Text("\(AppFormatters.currency(item.amount, symbol: currencySymbol)) · \(AppFormatters.percent(item.percentage))")
                                        .font(.caption2)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(
                                        selectedCategory == item.category
                                        ? Color(hex: item.category.colorHex).opacity(0.16)
                                        : Color.secondary.opacity(0.08)
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func findCategory(for angleValue: Double) -> ExpenseCategory? {
        var cumulative = 0.0
        for item in items {
            cumulative += item.amount
            if angleValue <= cumulative {
                return item.category
            }
        }
        return items.last?.category
    }
}
