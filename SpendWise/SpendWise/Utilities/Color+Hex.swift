//
//  Color+Hex.swift
//  SpendWise
//
//  Lets us write colours as hex strings like "#5B4CF0".
//  categories.json stores each category's colour this way (colorHex).
//

import SwiftUI
import UIKit

/// Splits "#RRGGBB" or "#RRGGBBAA" into red, green, blue and alpha values (0...1).
/// If the text is not valid hex we return grey, so a typo in the JSON never crashes the app.
private func rgbaComponents(from hex: String) -> (red: Double, green: Double, blue: Double, alpha: Double) {
    let cleaned = hex
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .replacingOccurrences(of: "#", with: "")

    guard cleaned.count == 6 || cleaned.count == 8,
          let value = UInt64(cleaned, radix: 16) else {
        return (0.56, 0.56, 0.58, 1)
    }

    if cleaned.count == 6 {
        // RRGGBB → shift each pair of hex digits into place
        return (Double((value >> 16) & 0xFF) / 255,
                Double((value >> 8) & 0xFF) / 255,
                Double(value & 0xFF) / 255,
                1)
    }

    // RRGGBBAA
    return (Double((value >> 24) & 0xFF) / 255,
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255)
}

extension Color {
    /// `Color(hex: "#5B4CF0")` → SwiftUI colour.
    init(hex: String) {
        let c = rgbaComponents(from: hex)
        self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: c.alpha)
    }
}

extension UIColor {
    /// UIKit version, used by Theme for colours that change between light and dark mode.
    convenience init(hex: String) {
        let c = rgbaComponents(from: hex)
        self.init(red: c.red, green: c.green, blue: c.blue, alpha: c.alpha)
    }
}
