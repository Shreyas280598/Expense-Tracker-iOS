import SwiftUI

struct TransactionRowView: View {
    let transaction: Transaction
    let accountName: String
    let currencySymbol: String

    private var amountColor: Color {
        switch transaction.type {
        case .expense: return .primary
        case .income: return FinTechTheme.emerald
        case .transfer: return FinTechTheme.indigo
        }
    }

    private var formattedAmount: String {
        switch transaction.type {
        case .expense:
            return AppFormatters.currency(-transaction.amount, symbol: currencySymbol)
        case .income:
            return AppFormatters.currency(transaction.amount, symbol: currencySymbol, showSign: true)
        case .transfer:
            return AppFormatters.currency(transaction.amount, symbol: currencySymbol)
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(hex: transaction.category.colorHex).opacity(0.16))
                    .frame(width: 44, height: 44)

                Image(systemName: transaction.category.systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color(hex: transaction.category.colorHex))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(transaction.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)

                    if transaction.isRecurring {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(FinTechTheme.cyan)
                    }

                    if transaction.splitGroupId != nil {
                        Image(systemName: "person.2.fill")
                            .font(.caption2)
                            .foregroundStyle(FinTechTheme.indigo)
                    }
                }

                HStack(spacing: 6) {
                    Text(transaction.category.localizedTitle)
                    Text("·")
                    Text(accountName)
                    if !transaction.merchant.isEmpty {
                        Text("·")
                        Text(transaction.merchant)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(formattedAmount)
                    .font(.subheadline.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(amountColor)

                Text(transaction.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}
