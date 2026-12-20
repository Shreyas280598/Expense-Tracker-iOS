import Foundation

struct DailySpendPoint: Identifiable, Equatable, Sendable {
    let id: Date
    let date: Date
    let amount: Double
}

struct CategoryBreakdownItem: Identifiable, Equatable, Sendable {
    var id: ExpenseCategory { category }
    let category: ExpenseCategory
    let amount: Double
    let percentage: Double
    let transactionCount: Int
}

struct PaymentBreakdownItem: Identifiable, Equatable, Sendable {
    var id: String { method }
    let method: String
    let amount: Double
    let percentage: Double
    let count: Int
}

struct BudgetAlertItem: Identifiable, Equatable, Sendable {
    var id: UUID { budget.id }
    let budget: Budget
    let spent: Double
    let utilizationPercent: Double

    var isAlertTriggered: Bool {
        utilizationPercent >= Double(budget.alertThresholdPercent)
    }

    var isOverBudget: Bool {
        spent > budget.monthlyLimit
    }
}

struct FinancialInsights: Equatable, Sendable {
    let healthScore: Int
    let savingsRatePercent: Double
    let netBalance: Double
    let periodIncome: Double
    let periodExpense: Double
    let netCashFlow: Double
    let dailyBurnRate: Double
    let projectedMonthlySpend: Double
    let categoryBreakdown: [CategoryBreakdownItem]
    let paymentBreakdown: [PaymentBreakdownItem]
    let sevenDayPulse: [DailySpendPoint]
    let budgetAlerts: [BudgetAlertItem]

    static let zero = FinancialInsights(
        healthScore: 0,
        savingsRatePercent: 0,
        netBalance: 0,
        periodIncome: 0,
        periodExpense: 0,
        netCashFlow: 0,
        dailyBurnRate: 0,
        projectedMonthlySpend: 0,
        categoryBreakdown: [],
        paymentBreakdown: [],
        sevenDayPulse: [],
        budgetAlerts: []
    )
}

struct ComputeFinancialInsightsUseCase: Sendable {
    init() {}

    func compute(
        accounts: [Account],
        transactions: [Transaction],
        budgets: [Budget],
        monthlyIncomeTarget: Double,
        period: AnalyticsPeriod = .thisMonth,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> FinancialInsights {
        let sevenDayPulse = buildSevenDayPulse(transactions: transactions, now: now, calendar: calendar)

        if accounts.isEmpty && transactions.isEmpty {
            return FinancialInsights(
                healthScore: 0,
                savingsRatePercent: 0,
                netBalance: 0,
                periodIncome: 0,
                periodExpense: 0,
                netCashFlow: 0,
                dailyBurnRate: 0,
                projectedMonthlySpend: 0,
                categoryBreakdown: [],
                paymentBreakdown: [],
                sevenDayPulse: sevenDayPulse,
                budgetAlerts: []
            )
        }

        let netBalance = accounts.reduce(0) { $0 + $1.balance }
        let range = dateRange(for: period, now: now, calendar: calendar)
        let periodTransactions = transactions.filter { $0.date >= range.start && $0.date <= range.end }

        let periodIncome = periodTransactions
            .filter { $0.type == .income }
            .reduce(0) { $0 + $1.amount }

        let periodExpenses = periodTransactions.filter { $0.type == .expense }
        let periodExpense = periodExpenses.reduce(0) { $0 + $1.amount }
        let netCashFlow = periodIncome - periodExpense

        let savingsRatePercent: Double
        if periodIncome > 0 {
            savingsRatePercent = max(-100, min(100, ((periodIncome - periodExpense) / periodIncome) * 100.0))
        } else {
            savingsRatePercent = 0
        }

        let elapsedDays = max(1, (calendar.dateComponents([.day], from: calendar.startOfDay(for: range.start), to: calendar.startOfDay(for: range.end)).day ?? 0) + 1)
        let dailyBurnRate = periodExpense / Double(elapsedDays)

        let daysInMonth = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        let projectedMonthlySpend = dailyBurnRate * Double(daysInMonth)

        // Category breakdown
        var categoryTotals: [ExpenseCategory: (amount: Double, count: Int)] = [:]
        for tx in periodExpenses {
            let current = categoryTotals[tx.category] ?? (0, 0)
            categoryTotals[tx.category] = (current.amount + tx.amount, current.count + 1)
        }
        let categoryBreakdown = categoryTotals.map { category, stats in
            CategoryBreakdownItem(
                category: category,
                amount: stats.amount,
                percentage: periodExpense > 0 ? (stats.amount / periodExpense) * 100.0 : 0,
                transactionCount: stats.count
            )
        }
        .sorted { $0.amount > $1.amount }

        // Payment breakdown
        var paymentTotals: [String: (amount: Double, count: Int)] = [:]
        for tx in periodExpenses {
            let method = tx.paymentMethod.isEmpty ? PaymentMethod.wallet.rawValue : tx.paymentMethod
            let current = paymentTotals[method] ?? (0, 0)
            paymentTotals[method] = (current.amount + tx.amount, current.count + 1)
        }
        let paymentBreakdown = paymentTotals.map { method, stats in
            PaymentBreakdownItem(
                method: method,
                amount: stats.amount,
                percentage: periodExpense > 0 ? (stats.amount / periodExpense) * 100.0 : 0,
                count: stats.count
            )
        }
        .sorted { $0.amount > $1.amount }

        // Current month budget alerts
        let currentMonthRange = dateRange(for: .thisMonth, now: now, calendar: calendar)
        let currentMonthExpenses = transactions.filter {
            $0.type == .expense && $0.date >= currentMonthRange.start && $0.date <= currentMonthRange.end
        }
        let budgetAlerts: [BudgetAlertItem] = budgets.map { budget in
            let spent = currentMonthExpenses
                .filter { $0.category == budget.category }
                .reduce(0) { $0 + $1.amount }
            let util = budget.monthlyLimit > 0 ? (spent / budget.monthlyLimit) * 100.0 : 0
            return BudgetAlertItem(budget: budget, spent: spent, utilizationPercent: util)
        }
        .sorted { $0.utilizationPercent > $1.utilizationPercent }

        // Health score (0 - 99)
        let healthScore = calculateHealthScore(
            netBalance: netBalance,
            periodIncome: periodIncome,
            periodExpense: periodExpense,
            savingsRatePercent: savingsRatePercent,
            monthlyIncomeTarget: monthlyIncomeTarget,
            budgetAlerts: budgetAlerts,
            hasTransactions: !transactions.isEmpty
        )

        return FinancialInsights(
            healthScore: healthScore,
            savingsRatePercent: savingsRatePercent,
            netBalance: netBalance,
            periodIncome: periodIncome,
            periodExpense: periodExpense,
            netCashFlow: netCashFlow,
            dailyBurnRate: dailyBurnRate,
            projectedMonthlySpend: projectedMonthlySpend,
            categoryBreakdown: categoryBreakdown,
            paymentBreakdown: paymentBreakdown,
            sevenDayPulse: sevenDayPulse,
            budgetAlerts: budgetAlerts
        )
    }

    private func calculateHealthScore(
        netBalance: Double,
        periodIncome: Double,
        periodExpense: Double,
        savingsRatePercent: Double,
        monthlyIncomeTarget: Double,
        budgetAlerts: [BudgetAlertItem],
        hasTransactions: Bool
    ) -> Int {
        if !hasTransactions && netBalance <= 0 {
            return 0
        }

        // 1. Savings rate score (0...40)
        let clampedSavings = max(0.0, min(50.0, savingsRatePercent))
        let savingsScore = (clampedSavings / 50.0) * 40.0

        // 2. Balance cushion score (0...25)
        let referenceDenominator = max(periodExpense, monthlyIncomeTarget, 1000.0)
        let cushionScore: Double
        if netBalance <= 0 {
            cushionScore = 0
        } else {
            cushionScore = min(1.0, netBalance / referenceDenominator) * 25.0
        }

        // 3. Budget adherence score (0...20)
        let budgetScore: Double
        if budgetAlerts.isEmpty {
            budgetScore = periodExpense > 0 ? 14.0 : 18.0
        } else {
            let overCount = budgetAlerts.filter(\.isOverBudget).count
            let ratioWithin = Double(budgetAlerts.count - overCount) / Double(budgetAlerts.count)
            budgetScore = ratioWithin * 20.0
        }

        // 4. Cash-flow / target discipline score (0...14)
        let flowScore: Double
        if periodIncome > periodExpense {
            flowScore = 14.0
        } else if periodIncome > 0 {
            flowScore = max(0, (periodIncome / max(1, periodExpense)) * 10.0)
        } else {
            flowScore = netBalance > 0 ? 8.0 : 0.0
        }

        let rawScore = Int((savingsScore + cushionScore + budgetScore + flowScore).rounded())
        return max(0, min(99, rawScore))
    }

    private func buildSevenDayPulse(
        transactions: [Transaction],
        now: Date,
        calendar: Calendar
    ) -> [DailySpendPoint] {
        let todayStart = calendar.startOfDay(for: now)
        var points: [DailySpendPoint] = []
        points.reserveCapacity(7)

        for offset in stride(from: -6, through: 0, by: 1) {
            guard let dayStart = calendar.date(byAdding: .day, value: offset, to: todayStart),
                  let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else {
                continue
            }
            let daySpend = transactions
                .filter { $0.type == .expense && $0.date >= dayStart && $0.date < dayEnd }
                .reduce(0) { $0 + $1.amount }
            points.append(DailySpendPoint(id: dayStart, date: dayStart, amount: daySpend))
        }

        return points
    }

    func dateRange(
        for period: AnalyticsPeriod,
        now: Date,
        calendar: Calendar = .current
    ) -> (start: Date, end: Date) {
        switch period {
        case .thisMonth:
            let components = calendar.dateComponents([.year, .month], from: now)
            let start = calendar.date(from: components) ?? calendar.startOfDay(for: now)
            return (start, now)

        case .lastMonth:
            let currentComponents = calendar.dateComponents([.year, .month], from: now)
            let thisMonthStart = calendar.date(from: currentComponents) ?? calendar.startOfDay(for: now)
            let lastMonthStart = calendar.date(byAdding: .month, value: -1, to: thisMonthStart) ?? thisMonthStart
            let lastMonthEnd = calendar.date(byAdding: .second, value: -1, to: thisMonthStart) ?? thisMonthStart
            return (lastMonthStart, lastMonthEnd)

        case .last30Days:
            let end = now
            let startDay = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now)) ?? now
            return (startDay, end)
        }
    }
}
