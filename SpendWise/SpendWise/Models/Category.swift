//
//  Category.swift
//  SpendWise
//
//  A spending category, decoded from Resources/categories.json by CategoryStore.
//  Codable lets JSONDecoder build these structs straight from the JSON.
//

import SwiftUI

struct Category: Codable, Identifiable, Hashable {
    let id: String          // "food"
    let name: String        // "Food"
    let icon: String        // SF Symbol name, e.g. "fork.knife"
    let colorHex: String    // "#FF8A3D"

    /// The colour as a SwiftUI Color (not stored in JSON, worked out from colorHex).
    var color: Color { Color(hex: colorHex) }

    /// Used when an expense points at a category id that is not in categories.json
    /// (for example after the JSON was edited). Shows a grey "?" instead of crashing.
    static func unknown(id: String) -> Category {
        Category(id: id,
                 name: id.isEmpty ? "Other" : id.capitalized,
                 icon: "questionmark.circle.fill",
                 colorHex: "#8E8E93")
    }
}

/// How much was spent in one category during a period.
/// Used by the Home chips and the Insights bar chart.
struct CategoryTotal: Identifiable, Equatable {
    let category: Category
    let total: Double
    /// This category's part of the period's total, 0...1 (0.45 = 45%).
    let share: Double

    var id: String { category.id }
}
