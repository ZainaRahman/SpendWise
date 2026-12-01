import SwiftUI

struct Category: Codable, Identifiable, Hashable {
    let id: String          
    let name: String        
    let icon: String        
    let colorHex: String    


    var color: Color { Color(hex: colorHex) }

    static func unknown(id: String) -> Category {
        Category(id: id,
                 name: id.isEmpty ? "Other" : id.capitalized,
                 icon: "questionmark.circle.fill",
                 colorHex: "#8E8E93")
    }
}

struct CategoryTotal: Identifiable, Equatable {
    let category: Category
    let total: Double

    let share: Double

    var id: String { category.id }
}
