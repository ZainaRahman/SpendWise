//
//  InsightsViewModel.swift
//  SpendWise
//
//  ★ Feature 2: Spending Insights
//  All the maths for the Insights screen. The calculation functions are
//  `nonisolated static` and take plain values (expenses, categories, month, today),
//  so they use no Firebase and no SwiftUI and can be unit tested directly.
//

import Foundation
import Combine

/// Spending on one day, for the daily bar chart.
struct DailyTotal: Identifiable, Equatable {
    let date: Date     // 00:00 of that day
    let total: Double
    var id: Date { date }
}

/// One auto-generated insight card.
struct Insight: Identifiable, Equatable {
    enum Tone: Equatable {
        case highlight   // brand colour
        case positive    // green (spent less)
        case negative    // red (spent more)
        case neutral     // grey
    }

    let id: String
    let icon: String     // SF Symbol
    let tone: Tone
    let title: String
    let message: String
}

/// Everything the Insights screen shows for one month.
struct InsightsReport: Equatable {
    let month: Date
    let total: Double
    let transactionCount: Int
    let categoryTotals: [CategoryTotal]   // largest first
    let dailyTotals: [DailyTotal]         // every day of the month
    let dailyAverage: Double
    let insights: [Insight]

    var isEmpty: Bool { transactionCount == 0 }
}

@MainActor
final class InsightsViewModel: ObservableObject {

    /// The month being shown (always the 1st of the month at 00:00).
    @Published private(set) var selectedMonth: Date = Date().startOfMonth

    var isCurrentMonth: Bool {
        selectedMonth.isInSameMonth(as: Date())
    }

    /// You can't look into future months.
    var canGoToNextMonth: Bool {
        selectedMonth < Date().startOfMonth
    }

    func showPreviousMonth() {
        selectedMonth = selectedMonth.adding(months: -1).startOfMonth
    }

    func showNextMonth() {
        guard canGoToNextMonth else { return }
        selectedMonth = selectedMonth.adding(months: 1).startOfMonth
    }

    /// The report for the selected month. Called from the view's body, so the
    /// screen updates by itself whenever the live expenses list changes.
    func report(expenses: [Expense], categories: [Category]) -> InsightsReport {
        Self.makeReport(expenses: expenses, categories: categories, month: selectedMonth, today: Date())
    }

    // MARK: - Pure calculations (no Firebase, no SwiftUI)

    nonisolated static func makeReport(expenses: [Expense], categories: [Category],
                                       month: Date, today: Date) -> InsightsReport {
        let monthStart = month.startOfMonth
        let monthExpenses = expenses.filter { $0.date.isInSameMonth(as: monthStart) }
        let previousExpenses = expenses.filter { $0.date.isInSameMonth(as: monthStart.adding(months: -1)) }

        let total = sum(monthExpenses)
        let categoryTotals = categoryTotals(for: monthExpenses, categories: categories)
        let dailyTotals = dailyTotals(for: monthExpenses, month: monthStart)
        let days = daysCounted(in: monthStart, today: today)
        let dailyAverage = days > 0 ? total / Double(days) : 0

        let insights = makeInsights(monthExpenses: monthExpenses,
                                    previousTotal: sum(previousExpenses),
                                    categoryTotals: categoryTotals,
                                    dailyTotals: dailyTotals,
                                    dailyAverage: dailyAverage,
                                    month: monthStart,
                                    today: today)

        return InsightsReport(month: monthStart,
                              total: total,
                              transactionCount: monthExpenses.count,
                              categoryTotals: categoryTotals,
                              dailyTotals: dailyTotals,
                              dailyAverage: dailyAverage,
                              insights: insights)
    }

    nonisolated static func sum(_ expenses: [Expense]) -> Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    /// Total per category, largest first. Every category from the JSON is included
    /// (zero bars too), plus any unknown category id found in the data.
    nonisolated static func categoryTotals(for expenses: [Expense], categories: [Category]) -> [CategoryTotal] {
        let total = sum(expenses)
        var byID: [String: Double] = [:]
        for expense in expenses {
            byID[expense.categoryID, default: 0] += expense.amount
        }

        var all = categories
        for id in byID.keys where !categories.contains(where: { $0.id == id }) {
            all.append(.unknown(id: id))
        }

        return all
            .map { category in
                let amount = byID[category.id] ?? 0
                return CategoryTotal(category: category, total: amount,
                                     share: total > 0 ? amount / total : 0)
            }
            .sorted { lhs, rhs in
                lhs.total == rhs.total ? lhs.category.name < rhs.category.name : lhs.total > rhs.total
            }
    }

    /// One entry for every day of the month (days with no spending are 0).
    nonisolated static func dailyTotals(for expenses: [Expense], month: Date) -> [DailyTotal] {
        let monthStart = month.startOfMonth
        var byDay: [Date: Double] = [:]
        for expense in expenses {
            byDay[expense.date.startOfDay, default: 0] += expense.amount
        }
        return (0..<monthStart.numberOfDaysInMonth).map { offset in
            let day = monthStart.adding(days: offset).startOfDay
            return DailyTotal(date: day, total: byDay[day] ?? 0)
        }
    }

    /// How many days to divide by for the daily average:
    /// the current month counts up to today; a past month counts all its days.
    nonisolated static func daysCounted(in month: Date, today: Date) -> Int {
        if month.isInSameMonth(as: today) { return today.dayOfMonth }
        if month > today { return 0 }
        return month.numberOfDaysInMonth
    }

    /// Builds the auto-generated insight cards.
    nonisolated static func makeInsights(monthExpenses: [Expense],
                                         previousTotal: Double,
                                         categoryTotals: [CategoryTotal],
                                         dailyTotals: [DailyTotal],
                                         dailyAverage: Double,
                                         month: Date,
                                         today: Date) -> [Insight] {
        let total = sum(monthExpenses)
        guard total > 0 else { return [] }

        let isCurrent = month.isInSameMonth(as: today)
        let period = isCurrent ? "this month" : "in \(Formatters.monthName(month))"
        let lastPeriod = isCurrent ? "last month" : "in \(Formatters.monthName(month.adding(months: -1)))"
        var insights: [Insight] = []

        // 1. Top category, e.g. "Food is your top category this month (45%)."
        if let top = categoryTotals.first, top.total > 0 {
            insights.append(Insight(
                id: "top-category",
                icon: top.category.icon,
                tone: .highlight,
                title: "Top category",
                message: "\(top.category.name) is your top category \(period) (\(Formatters.percent(top.share)))."
            ))
        }

        // 2. Compared with the month before, e.g. "You spent 20% less than last month 🎉"
        if previousTotal > 0 {
            let change = (total - previousTotal) / previousTotal
            let percent = Int((abs(change) * 100).rounded())
            if percent == 0 {
                insights.append(Insight(id: "compare", icon: "equal.circle.fill", tone: .neutral,
                                        title: "Compared with \(lastPeriod)",
                                        message: "You spent about the same as \(lastPeriod)."))
            } else if change < 0 {
                insights.append(Insight(id: "compare", icon: "arrow.down.right.circle.fill", tone: .positive,
                                        title: "Compared with \(lastPeriod)",
                                        message: "You spent \(percent)% less than \(lastPeriod) 🎉"))
            } else {
                insights.append(Insight(id: "compare", icon: "arrow.up.right.circle.fill", tone: .negative,
                                        title: "Compared with \(lastPeriod)",
                                        message: "You spent \(percent)% more than \(lastPeriod)."))
            }
        } else {
            insights.append(Insight(id: "compare", icon: "sparkles", tone: .neutral,
                                    title: "Compared with \(lastPeriod)",
                                    message: "Nothing was recorded \(lastPeriod), so there's nothing to compare yet."))
        }

        // 3. Highest spending day, e.g. "Highest spending day: Friday (14 Nov, ৳2,300)."
        if let peak = dailyTotals.max(by: { $0.total < $1.total }), peak.total > 0 {
            insights.append(Insight(
                id: "peak-day",
                icon: "calendar.badge.exclamationmark",
                tone: .highlight,
                title: "Highest spending day",
                message: "Highest spending day: \(Formatters.weekday(peak.date)) "
                    + "(\(Formatters.dayMonth(peak.date)), \(Formatters.currency(peak.total)))."
            ))
        }

        // 4. Daily average
        insights.append(Insight(
            id: "average",
            icon: "chart.bar.fill",
            tone: .neutral,
            title: "Daily average",
            message: "You're averaging \(Formatters.wholeCurrency(dailyAverage)) a day \(period)."
        ))

        // 5. Biggest single expense
        if let biggest = monthExpenses.max(by: { $0.amount < $1.amount }) {
            insights.append(Insight(
                id: "biggest",
                icon: "arrow.up.forward.app.fill",
                tone: .neutral,
                title: "Biggest expense",
                message: "\(biggest.title): \(Formatters.currency(biggest.amount)) on \(Formatters.dayMonth(biggest.date))."
            ))
        }

        return insights
    }
}
