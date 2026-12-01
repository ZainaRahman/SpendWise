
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
