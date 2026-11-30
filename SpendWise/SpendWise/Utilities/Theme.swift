//
//  Theme.swift
//  SpendWise
//
//  One place for every colour, corner radius and spacing value.
//  Change a value here and the whole app follows.
//

import SwiftUI
import UIKit

enum Theme {

    // MARK: - Brand colours

    /// Deep indigo, the main brand colour.
    static let primary = Color(hex: "#5B4CF0")

    /// Purple → indigo → blue. Used on the logo, buttons and the total card.
    static let brandGradient = LinearGradient(
        colors: [Color(hex: "#7B5CF5"), primary, Color(hex: "#3F7CF4")],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: - Surfaces (these change automatically in dark mode)

    /// Page background: #F5F6FA in light mode, the system background in dark mode.
    static let background = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemBackground : UIColor(hex: "#F5F6FA")
    })

    /// Cards and text fields: white in light mode, a raised grey in dark mode.
    static let card = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? .secondarySystemBackground : .white
    })

    /// Thin outline around text fields.
    static let border = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.08) : UIColor(hex: "#E4E6EF")
    })

    // MARK: - Status colours (Budget Guard)

    static let success = Color(hex: "#22C55E")   // under 70% of the budget
    static let warning = Color(hex: "#F59E0B")   // 70–99%
    static let danger = Color(hex: "#EF4444")    // 100% or more

    // MARK: - Shapes

    static let cardRadius: CGFloat = 20
    static let fieldRadius: CGFloat = 14
    static let buttonRadius: CGFloat = 16

    // MARK: - Spacing

    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 28
    }
}

// MARK: - Card style

/// White rounded card (radius 20) with a soft shadow.
struct CardBackground: ViewModifier {
    /// @Environment reads a value SwiftUI provides. Here: is the phone in light or dark mode?
    /// Shadows are invisible on a black background, so we only draw them in light mode.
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
    /// `.cardStyle()` turns any view into a white rounded card.
    func cardStyle(padding: CGFloat = Theme.Spacing.l) -> some View {
        modifier(CardBackground(padding: padding))
    }

    /// Fills the whole screen (behind the safe areas too) with the page background.
    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }

    /// Closes the keyboard. The decimal pad has no Return key, so forms call this
    /// from a "Done" button above the keyboard.
    @MainActor
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}
