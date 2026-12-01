import SwiftUI
import UIKit

enum Theme {
    static let primary = Color(hex: "#5B4CF0")
    static let brandGradient = LinearGradient(
        colors: [Color(hex: "#7B5CF5"), primary, Color(hex: "#3F7CF4")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let background = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemBackground : UIColor(hex: "#F5F6FA")
    })

    static let card = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .secondarySystemBackground : .white
    })

    static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor(hex: "#E4E6EF")
    })

    static let success = Color(hex: "#22C55E")
    static let warning = Color(hex: "#F59E0B")
    static let danger = Color(hex: "#EF4444")
    static let cardRadius: CGFloat = 20
    static let fieldRadius: CGFloat = 14
    static let buttonRadius: CGFloat = 16

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 28
    }
}

struct CardBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous)
                    .fill(Theme.card)
                    .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.06),
                            radius: 14, x: 0, y: 6)
            )
    }
}

extension View {
    func cardStyle(padding: CGFloat = Theme.Spacing.l) -> some View {
        modifier(CardBackground(padding: padding))
    }

    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }

    @MainActor
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}

private func rgbaComponents(from hex: String) -> (red: Double, green: Double, blue: Double, alpha: Double) {
    let cleaned = hex
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: "#", with: "")

    guard cleaned.count == 6 || cleaned.count == 8,
          let value = UInt64(cleaned, radix: 16) else {
        return (0.56, 0.56, 0.58, 1)
    }

    if cleaned.count == 6 {
        return (Double((value >> 16) & 0xFF) / 255,
                Double((value >> 8) & 0xFF) / 255,
                Double(value & 0xFF) / 255,
                1)
    }

    return (Double((value >> 24) & 0xFF) / 255,
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255)
}

extension Color {
    init(hex: String) {
        let c = rgbaComponents(from: hex)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: c.alpha)
    }
}

extension UIColor {
    convenience init(hex: String) {
        let c = rgbaComponents(from: hex)
        self.init(red: c.red, green: c.green, blue: c.blue, alpha: c.alpha)
    }
}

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

extension Date {
    var startOfMonth: Date {
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.year, .month], from: self)
        return calendar.date(from: parts) ?? self
    }

    func isInSameMonth(as other: Date) -> Bool {
        Calendar.current.isDate(self, equalTo: other, toGranularity: .month)
    }

    var numberOfDaysInMonth: Int {
        Calendar.current.range(of: .day, in: .month, for: self)?.count ?? 30
    }

    var dayOfMonth: Int {
        Calendar.current.component(.day, from: self)
    }

    var daysLeftInMonth: Int {
        numberOfDaysInMonth - dayOfMonth + 1
    }
}

@MainActor
enum Haptics {
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
