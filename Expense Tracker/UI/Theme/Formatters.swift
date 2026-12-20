import Foundation

enum AppFormatters {
    static func currency(
        _ amount: Double,
        symbol: String,
        showSign: Bool = false,
        compact: Bool = false
    ) -> String {
        let absValue = abs(amount)
        let prefix: String
        if amount < 0 {
            prefix = "-"
        } else if showSign && amount > 0 {
            prefix = "+"
        } else {
            prefix = ""
        }

        if compact && absValue >= 1_000_000 {
            return String(format: "%@%@%.1fM", prefix, symbol, absValue / 1_000_000)
        }
        if compact && absValue >= 10_000 {
            return String(format: "%@%@%.1fK", prefix, symbol, absValue / 1_000)
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = symbol == "¥" ? 0 : 2
        formatter.maximumFractionDigits = symbol == "¥" ? 0 : 2
        let formatted = formatter.string(from: NSNumber(value: absValue)) ?? String(format: "%.2f", absValue)
        return "\(prefix)\(symbol)\(formatted)"
    }

    static func percent(_ value: Double) -> String {
        String(format: "%.1f%%", value)
    }

    static func shortDate(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    static func relativeDayHeader(_ date: Date, calendar: Calendar = .current) -> String {
        if calendar.isDateInToday(date) {
            return String(localized: "Today")
        }
        if calendar.isDateInYesterday(date) {
            return String(localized: "Yesterday")
        }
        return date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }
}
