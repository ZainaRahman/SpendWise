//
//  CategoryPickerView.swift
//  SpendWise
//
//  Lets the user choose a category. The choices come from categories.json
//  (loaded by the CategoryStore actor), not from hard-coded values.
//

import SwiftUI

struct CategoryPickerView: View {
    let categories: [Category]

    /// @Binding: the chosen category id belongs to the parent form (its @State).
    @Binding var selectedID: String

    private var selected: Category? {
        categories.first { $0.id == selectedID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Category")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                if let selected {
                    CategoryIconView(category: selected, size: 34)
                        .transition(.scale.combined(with: .opacity))
                        .id(selected.id)   // a new id makes SwiftUI animate the icon swap
                }

                // Picker built from the JSON categories. `.tag` links each row to an id.
                Picker("Category", selection: $selectedID) {
                    // Text only: the coloured icon on the left already shows the category.
                    ForEach(categories) { category in
                        Text(category.name)
                            .tag(category.id)
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
                .labelsHidden()

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minHeight: 54)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedID)
        }
    }
}

struct CategoryPickerView_Previews: PreviewProvider {
    static let sample = [
        Category(id: "food", name: "Food", icon: "fork.knife", colorHex: "#FF8A3D"),
        Category(id: "transport", name: "Transport", icon: "car.fill", colorHex: "#3B82F6")
    ]

    static var previews: some View {
        CategoryPickerView(categories: sample, selectedID: .constant("food"))
            .padding()
            .screenBackground()
    }
}
