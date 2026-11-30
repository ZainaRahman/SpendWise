//
//  EditExpenseView.swift
//  SpendWise
//
//  Detail / edit screen for one expense. Opened by tapping a row
//  (NavigationLink(value:) → navigationDestination in MainTabView).
//  Uses the same @Binding form components as Add Expense, pre-filled.
//

import SwiftUI

struct EditExpenseView: View {
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @Environment(\.dismiss): pops this screen off the navigation stack after save / delete.
    @Environment(\.dismiss) private var dismiss

    let expense: Expense

    // @State form fields, pre-filled from the expense in init below.
    @State private var title: String
    @State private var amountText: String
    @State private var categoryID: String
    @State private var date: Date
    @State private var note: String

    @State private var isSaving = false
    @State private var isDeleting = false
    @State private var showDeleteConfirmation = false
    @State private var formCheck: ExpenseFormCheck?
    @State private var errorMessage: String?

    init(expense: Expense) {
        self.expense = expense
        // `_title` is the State wrapper itself; this is how you give @State a starting
        // value that comes from outside the view.
        _title = State(initialValue: expense.title)
        _amountText = State(initialValue: Formatters.plainAmount(expense.amount))
        _categoryID = State(initialValue: expense.categoryID)
        _date = State(initialValue: expense.date)
        _note = State(initialValue: expense.note)
    }

    /// Save is only enabled when something actually changed.
    private var hasChanges: Bool {
        let check = ExpenseViewModel.validateForm(title: title, amountText: amountText,
                                                  categoryID: categoryID, date: date, note: note)
        guard let input = check.input else { return true }   // let Save show the errors
        return input != expense.input
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                summaryHeader

                ExpenseFormFields(categories: expenseVM.categories,
                                  title: $title,
                                  amountText: $amountText,
                                  categoryID: $categoryID,
                                  date: $date,
                                  note: $note,
                                  errors: formCheck)

                if let errorMessage {
                    MessageBanner(style: .error, message: errorMessage)
                        .transition(.opacity)
                }

                PrimaryButton(title: "Save Changes", systemImage: "checkmark",
                              isLoading: isSaving, isDisabled: !hasChanges || isDeleting) {
                    attemptSave()
                }
                .padding(.top, 4)

                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    HStack {
                        if isDeleting {
                            ProgressView()
                        } else {
                            Label("Delete Expense", systemImage: "trash")
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.bordered)
                .tint(Theme.danger)
                .disabled(isSaving || isDeleting)
            }
            .padding(Theme.Spacing.xl)
            .animation(.easeInOut(duration: 0.25), value: errorMessage)
        }
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle("Edit Expense")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
            }
        }
        .onChange(of: title) { _ in revalidateIfNeeded() }
        .onChange(of: amountText) { _ in revalidateIfNeeded() }
        // Confirmation alert before deleting.
        .alert("Delete this expense?", isPresented: $showDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                Task { await delete() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("\"\(expense.title)\" (\(Formatters.currency(expense.amount))) will be removed. This can't be undone.")
        }
    }

    private var summaryHeader: some View {
        let category = expenseVM.category(for: expense.categoryID)
        return HStack(spacing: 14) {
            CategoryIconView(category: category, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(expense.title)
                    .font(.headline)
                    .lineLimit(2)
                Text("Added \(Formatters.mediumDate(expense.createdAt))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(Formatters.currency(expense.amount))
                .font(.title3.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .cardStyle()
    }

    private func revalidateIfNeeded() {
        guard formCheck != nil else { return }
        formCheck = ExpenseViewModel.validateForm(title: title, amountText: amountText,
                                                  categoryID: categoryID, date: date, note: note)
    }

    private func attemptSave() {
        hideKeyboard()
        errorMessage = nil
        let check = ExpenseViewModel.validateForm(title: title, amountText: amountText,
                                                  categoryID: categoryID, date: date, note: note)
        formCheck = check
        guard let input = check.input else {
            Haptics.warning()
            return
        }
        Task { await save(input) }
    }

    private func save(_ input: ExpenseInput) async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await expenseVM.updateExpense(expense, with: input)   // Firestore updateData
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    private func delete() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await expenseVM.deleteExpense(expense)                 // Firestore delete
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}
