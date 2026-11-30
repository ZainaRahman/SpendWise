//
//  AddExpenseView.swift
//  SpendWise
//
//  The "+" sheet. Validates the form, runs the Budget Guard check, saves with
//  async/await while the button shows a spinner, then closes itself.
//

import SwiftUI

struct AddExpenseView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @Environment(\.dismiss): SwiftUI's "close this screen" action.
    /// We call it after a successful save to close the sheet.
    @Environment(\.dismiss) private var dismiss

    // @State: the form fields. They belong to this screen only, and are passed
    // to ExpenseFormFields as @Binding so the child can edit them.
    @State private var title = ""
    @State private var amountText = ""
    @State private var categoryID = ""
    @State private var date = Date()
    @State private var note = ""

    // @State: screen status flags.
    @State private var isSaving = false
    @State private var formCheck: ExpenseFormCheck?          // set on the first Save tap
    @State private var errorMessage: String?
    @State private var liveWarning: BudgetWarning?           // banner while typing
    @State private var pendingInput: ExpenseInput?           // waiting for "Save anyway"
    @State private var showBudgetAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                // ★ Budget Guard banner: appears as soon as the typed amount would take
                // this month to 80% or more of the budget.
                if let liveWarning {
                    MessageBanner(style: liveWarning.severity == .overBudget ? .error : .warning,
                                  title: liveWarning.title,
                                  message: liveWarning.message)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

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

                PrimaryButton(title: "Save Expense", systemImage: "checkmark", isLoading: isSaving) {
                    attemptSave()
                }
                .padding(.top, 4)
            }
            .padding(Theme.Spacing.xl)
            .animation(.easeInOut(duration: 0.25), value: liveWarning)
            .animation(.easeInOut(duration: 0.25), value: errorMessage)
        }
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle("Add Expense")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .disabled(isSaving)
            }
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
            }
        }
        .interactiveDismissDisabled(isSaving)   // can't swipe the sheet away mid-save
        .onAppear {
            if categoryID.isEmpty {
                categoryID = expenseVM.categories.first?.id ?? ""
            }
        }
        // iOS 16 style .onChange(of:perform:): re-check Budget Guard while the user types.
        .onChange(of: amountText) { _ in updateLiveWarning() }
        .onChange(of: date) { _ in updateLiveWarning() }
        .onChange(of: title) { _ in revalidateIfNeeded() }
        .alert(liveWarning?.title ?? "Budget warning", isPresented: $showBudgetAlert) {
            Button("Save anyway") {
                if let pendingInput {
                    Task { await save(pendingInput) }
                }
            }
            Button("Cancel", role: .cancel) {
                pendingInput = nil
            }
        } message: {
            Text(liveWarning?.message ?? "")
        }
    }

    // MARK: - Budget Guard

    /// Budget Guard check for an amount on a given date. The budget is monthly, so
    /// we add the amount to what was already spent in THAT expense's month.
    private func budgetWarning(amount: Double, date: Date) -> BudgetWarning? {
        BudgetViewModel.warning(budget: auth.profile?.monthlyBudget ?? 0,
                                spentSoFar: expenseVM.total(inMonthOf: date),
                                adding: amount)
    }

    private func updateLiveWarning() {
        let amount = Formatters.amount(from: amountText) ?? 0
        liveWarning = budgetWarning(amount: amount, date: date)
        revalidateIfNeeded()
    }

    /// After the first Save tap, keep the red error messages in sync while typing.
    private func revalidateIfNeeded() {
        guard formCheck != nil else { return }
        formCheck = ExpenseViewModel.validateForm(title: title, amountText: amountText,
                                                  categoryID: categoryID, date: date, note: note)
    }

    // MARK: - Saving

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

        // ★ Budget Guard: going to 80% / 100%+? Ask before saving.
        if let warning = budgetWarning(amount: input.amount, date: input.date) {
            liveWarning = warning
            pendingInput = input
            showBudgetAlert = true
            Haptics.warning()
            return
        }

        // Task { } starts async work from a normal (synchronous) button action.
        Task { await save(input) }
    }

    private func save(_ input: ExpenseInput) async {
        isSaving = true
        defer { isSaving = false }

        do {
            // await: suspends until Firestore confirms the write. The UI stays responsive
            // and the button shows its spinner meanwhile.
            try await expenseVM.addExpense(input)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}
