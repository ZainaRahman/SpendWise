//
//  ExpenseFormFields.swift
//  SpendWise
//
//  The fields shared by Add Expense and Edit Expense:
//  amount, title, category, date and note.
//  Every field is a @Binding, so the parent screen owns the values (@State)
//  and both screens reuse exactly the same components.
//

import SwiftUI

struct ExpenseFormFields: View {
    let categories: [Category]

    // @Binding: each value is owned by AddExpenseView / EditExpenseView.
    @Binding var title: String
    @Binding var amountText: String
    @Binding var categoryID: String
    @Binding var date: Date
    @Binding var note: String

    /// nil until the user first taps Save, so we don't show red errors on an empty form.
    var errors: ExpenseFormCheck? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            AmountInputView(amountText: $amountText, errorMessage: errors?.amountError)

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Title")
                CustomTextField(placeholder: "e.g. Lunch, bus fare, notebook",
                                icon: "pencil",
                                text: $title,
                                errorMessage: errors?.titleError)
            }

            CategoryPickerView(categories: categories, selectedID: $categoryID)

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Date")
                HStack(spacing: 12) {
                    Image(systemName: "calendar")
                        .foregroundStyle(Theme.primary)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    // DatePicker: no future dates (`in: ...Date()`), date only, compact style.
                    DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: .date)
                        .datePickerStyle(.compact)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(minHeight: 54)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.fieldRadius, style: .continuous)
                        .stroke(Theme.border, lineWidth: 1)
                )
            }

            VStack(alignment: .leading, spacing: 6) {
                fieldLabel("Note (optional)")
                NoteTextField(placeholder: "Anything to remember?", text: $note,
                              errorMessage: errors?.noteError)
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
    }
}
