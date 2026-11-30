//
//  Formatters.swift
//  SpendWise
//
//  Turns numbers and dates into text (and typed text back into numbers).
//  Formatters are expensive to create, so each one is made once and reused.
//

import Foundation

enum Formatters {

    // MARK: - Currency

    /// The currency symbol shown everywhere in the app.
    /// Change it here (for example to "$" or "₹") and every screen follows.
    static let currencySymbol = "৳"

    /// 1250.5 → "1,250.5" (grouping separators, at most 2 decimals).
    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    /// 1250.5 → "৳1,250.5". Negative numbers put the minus first: "-৳300".
    static func currency(_ amount: Double) -> String {
        let number = amountFormatter.string(from: NSNumber(value: abs(amount))) ?? "0"
        return amount < 0 ? "-\(currencySymbol)\(number)" : "\(currencySymbol)\(number)"
    }

    /// Rounded to whole taka, for averages: 412.5 → "৳413".
    static func wholeCurrency(_ amount: Double) -> String {
        currency(amount.rounded())
    }

    /// Short form for chart axes: 950 → "৳950", 12500 → "৳12.5k", 2300000 → "৳2.3M".
    static func compactCurrency(_ amount: Double) -> String {
        let value = abs(amount)
        let text: String
        switch value {
        case 1_000_000...:
            text = String(format: "%.1fM", value / 1_000_000)
        case 1_000...:
            text = String(format: "%.1fk", value / 1_000)
        default:
            text = String(format: "%.0f", value)
        }
        let trimmed = text.replacingOccurrences(of: ".0", with: "")
        return amount < 0 ? "-\(currencySymbol)\(trimmed)" : "\(currencySymbol)\(trimmed)"
    }

    /// Plain number for pre-filling a text field: 250.0 → "250", 99.5 → "99.5".
    /// Always uses "." and no grouping, the same format AmountInputView produces.
    static func plainAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }

    /// Reads what the user typed. "12.5" or "12,5" → 12.5. Empty or invalid → nil.
    static func amount(from text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }

    /// 0.456 → "46%"
    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }

    // MARK: - Dates

    /// Builds a date formatter from a template, so the order of day / month
    /// follows the user's region automatically.
    private static func dateFormatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    private static let mediumDateFormatter = dateFormatter("d MMM yyyy")      // 27 Nov 2026
    private static let monthYearFormatter = dateFormatter("MMMM yyyy")        // November 2026
    private static let monthFormatter = dateFormatter("MMMM")                 // November
    private static let longDayFormatter = dateFormatter("EEEE d MMMM")        // Friday, 27 November
    private static let weekdayFormatter = dateFormatter("EEEE")               // Friday
    private static let dayMonthFormatter = dateFormatter("d MMM")             // 27 Nov

    static func mediumDate(_ date: Date) -> String { mediumDateFormatter.string(from: date) }
    static func monthYear(_ date: Date) -> String { monthYearFormatter.string(from: date) }
    static func monthName(_ date: Date) -> String { monthFormatter.string(from: date) }
    static func longDay(_ date: Date) -> String { longDayFormatter.string(from: date) }
    static func weekday(_ date: Date) -> String { weekdayFormatter.string(from: date) }
    static func dayMonth(_ date: Date) -> String { dayMonthFormatter.string(from: date) }
}
