//
//  ExpenseRowView.swift
//  SpendWise
//
//  One expense in a list: coloured circle with the category icon,
//  title + date, and the amount in bold on the right.
//

import SwiftUI

struct ExpenseRowView: View {
    let expense: Expense
    let category: Category

    var body: some View {
        HStack(spacing: 14) {
            CategoryIconView(category: category)

            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Text("\(category.name) · \(Formatters.mediumDate(expense.date))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            Text(Formatters.currency(expense.amount))
                .font(.body.weight(.bold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())   // the whole row is tappable, not just the text
        .accessibilityElement(children: .combine)
    }
}

/// A category's SF Symbol inside a circle tinted with the category colour.
struct CategoryIconView: View {
    let category: Category
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: category.icon)
            .font(.system(size: size * 0.4, weight: .semibold))
            .foregroundStyle(category.color)
            .frame(width: size, height: size)
            .background(category.color.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
    }
}

struct ExpenseRowView_Previews: PreviewProvider {
    static var previews: some View {
        ExpenseRowView(
            expense: Expense(id: "1", title: "Lunch at the canteen", amount: 180, categoryID: "food",
                             date: Date(), note: "", createdAt: Date()),
            category: Category(id: "food", name: "Food", icon: "fork.knife", colorHex: "#FF8A3D")
        )
        .padding()
    }
}
