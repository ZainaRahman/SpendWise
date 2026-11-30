//
//  Date+Extensions.swift
//  SpendWise
//
//  Month and day helpers used by the budget maths, History grouping and Insights.
//  They all use Calendar.current, so they follow the user's time zone.
//

import Foundation

extension Date {

    /// 00:00 on the first day of this date's month. 27 Nov 15:30 → 1 Nov 00:00.
    var startOfMonth: Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.year, .month], from: self)
        return calendar.date(from: parts) ?? self
    }

    /// 00:00 on this date.
    var startOfDay: Date {
        Calendar.current.startOfDay(for: self)
    }

    /// The same moment `months` months later (negative goes back).
    func adding(months: Int) -> Date {
        Calendar.current.date(byAdding: .month, value: months, to: self) ?? self
    }

    /// The same moment `days` days later (negative goes back).
    func adding(days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: self) ?? self
    }

    /// True when both dates are in the same month of the same year.
    func isInSameMonth(as other: Date) -> Bool {
        Calendar.current.isDate(self, equalTo: other, toGranularity: .month)
    }

    /// True when both dates are on the same calendar day.
    func isInSameDay(as other: Date) -> Bool {
        Calendar.current.isDate(self, inSameDayAs: other)
    }

    /// 28, 29, 30 or 31.
    var numberOfDaysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: self)?.count ?? 30
    }

    /// 1...31
    var dayOfMonth: Int {
        Calendar.current.component(.day, from: self)
    }

    /// Days left in this month, counting today. On 27 Nov → 4 (27, 28, 29, 30).
    /// Used for the daily safe-to-spend amount.
    var daysLeftInMonth: Int {
        numberOfDaysInMonth - dayOfMonth + 1
    }
}
