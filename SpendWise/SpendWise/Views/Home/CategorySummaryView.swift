//
//  CategorySummaryView.swift
//  SpendWise
//
//  Four chips on Home (Food, Transport, Shopping, Education), each with
//  the category icon, colour and how much was spent on it this month.
//

import SwiftUI

struct CategorySummaryView: View {
    let totals: [CategoryTotal]

    /// Two flexible columns: fits an iPhone SE and still looks right on a Pro Max.
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(totals) { item in
                HStack(spacing: 10) {
                    CategoryIconView(category: item.category, size: 38)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.category.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(Formatters.currency(item.total))
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                }
                .cardStyle(padding: 12)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct CategorySummaryView_Previews: PreviewProvider {
    static var previews: some View {
        CategorySummaryView(totals: [
            CategoryTotal(category: Category(id: "food", name: "Food", icon: "fork.knife", colorHex: "#FF8A3D"),
                          total: 4200, share: 0.5),
            CategoryTotal(category: Category(id: "transport", name: "Transport", icon: "car.fill", colorHex: "#3B82F6"),
                          total: 1200, share: 0.2)
        ])
        .padding()
        .screenBackground()
    }
}
