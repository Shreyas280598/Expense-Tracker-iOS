import Foundation

struct ExportTransactionsCsvUseCase: Sendable {
    init() {}

    func export(transactions: [Transaction], accountsById: [UUID: Account]) -> String {
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime]

        var rows: [String] = []
        rows.append("Date,Title,Type,Category,Amount,Account,Merchant,Payment Method,Tags,Recurring,Notes")

        let sorted = transactions.sorted { $0.date > $1.date }
        for tx in sorted {
            let dateStr = isoFormatter.string(from: tx.date)
            let accountName = accountsById[tx.accountId]?.name ?? "Unknown"
            let amountStr = String(format: "%.2f", tx.amount)
            let tagsStr = tx.tags.joined(separator: "; ")
            let recurringStr = tx.isRecurring ? (tx.recurrenceInterval?.rawValue ?? "yes") : "no"

            let fields = [
                dateStr,
                tx.title,
                tx.type.rawValue,
                tx.category.rawEnglishTitle,
                amountStr,
                accountName,
                tx.merchant,
                tx.paymentMethod,
                tagsStr,
                recurringStr,
                tx.notes
            ]

            rows.append(fields.map { Self.escapeCsvField($0) }.joined(separator: ","))
        }

        return rows.joined(separator: "\r\n")
    }

    func exportToTemporaryFile(
        transactions: [Transaction],
        accountsById: [UUID: Account]
    ) throws -> URL {
        let csv = export(transactions: transactions, accountsById: accountsById)
        let fileName = "expense-tracker-export-\(Int(Date().timeIntervalSince1970)).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try csv.write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    static func escapeCsvField(_ value: String) -> String {
        let needsQuoting = value.contains(",") || value.contains("\"") || value.contains("\n") || value.contains("\r")
        guard needsQuoting else { return value }
        let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
        return "\"\(escaped)\""
    }
}
