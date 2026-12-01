
import Foundation

enum Formatters {

    static let currencySymbol = "৳"

    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    static func currency(_ amount: Double) -> String {
        let number = amountFormatter.string(from: NSNumber(value: abs(amount))) ?? "0"
        return amount < 0 ? "-\(currencySymbol)\(number)" : "\(currencySymbol)\(number)"
    }

    static func wholeCurrency(_ amount: Double) -> String {
        currency(amount.rounded())
    }

    static func plainAmount(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "\(amount)"
    }

    static func amount(from text: String) -> Double? {
        let cleaned = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty, let value = Double(cleaned), value.isFinite else { return nil }
        return value
    }

    static func percent(_ fraction: Double) -> String {
        "\(Int((fraction * 100).rounded()))%"
    }

    private static func dateFormatter(_ template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    private static let mediumDateFormatter = dateFormatter("d MMM yyyy")     
    private static let monthYearFormatter = dateFormatter("MMMM yyyy")        
    private static let monthFormatter = dateFormatter("MMMM")                
    private static let longDayFormatter = dateFormatter("EEEE d MMMM")      

    static func mediumDate(_ date: Date) -> String { mediumDateFormatter.string(from: date) }
    static func monthYear(_ date: Date) -> String { monthYearFormatter.string(from: date) }
    static func monthName(_ date: Date) -> String { monthFormatter.string(from: date) }
    static func longDay(_ date: Date) -> String { longDayFormatter.string(from: date) }
}
