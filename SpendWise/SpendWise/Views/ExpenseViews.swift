import SwiftUI

struct AddExpenseView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var amountText = ""
    @State private var categoryID = ""
    @State private var date = Date()
    @State private var note = ""
    @State private var isSaving = false
    @State private var formCheck: ExpenseFormCheck?
    @State private var errorMessage: String?
    @State private var liveWarning: BudgetWarning?
    @State private var pendingInput: ExpenseInput?
    @State private var showBudgetAlert = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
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
        .interactiveDismissDisabled(isSaving)
        .onAppear {
            if categoryID.isEmpty {
                categoryID = expenseVM.categories.first?.id ?? ""
            }
        }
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

        if let warning = budgetWarning(amount: input.amount, date: input.date) {
            liveWarning = warning
            pendingInput = input
            showBudgetAlert = true
            Haptics.warning()
            return
        }

        Task { await save(input) }
    }

    private func save(_ input: ExpenseInput) async {
        isSaving = true
        defer { isSaving = false }

        do {
            try await expenseVM.addExpense(input)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}

struct EditExpenseView: View {
    @EnvironmentObject private var expenseVM: ExpenseViewModel
    @Environment(\.dismiss) private var dismiss
    let expense: Expense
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

        _title = State(initialValue: expense.title)
        _amountText = State(initialValue: Formatters.plainAmount(expense.amount))
        _categoryID = State(initialValue: expense.categoryID)
        _date = State(initialValue: expense.date)
        _note = State(initialValue: expense.note)
    }

    private var hasChanges: Bool {
        let check = ExpenseViewModel.validateForm(title: title, amountText: amountText,
                                                  categoryID: categoryID, date: date, note: note)
        guard let input = check.input else { return true }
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
            try await expenseVM.updateExpense(expense, with: input)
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
            try await expenseVM.deleteExpense(expense)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }
}

struct ExpenseFormFields: View {
    let categories: [Category]
    @Binding var title: String
    @Binding var amountText: String
    @Binding var categoryID: String
    @Binding var date: Date
    @Binding var note: String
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

struct ExpenseHistoryView: View {
    @EnvironmentObject private var expenseVM: ExpenseViewModel
    @State private var searchText = ""
    @State private var selectedCategoryID = Self.allID
    @State private var deleteError: String?
    private static let allID = "all"

    var body: some View {
        let filtered = expenseVM.filteredExpenses(
            searchText: searchText,
            categoryID: selectedCategoryID == Self.allID ? nil : selectedCategoryID
        )
        let sections = expenseVM.groupedByMonth(filtered)

        List {
            Section {
                Picker("Category", selection: $selectedCategoryID) {
                    Text("All").tag(Self.allID)
                    ForEach(expenseVM.categories) { category in
                        Text(category.name).tag(category.id)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            }

            if !expenseVM.hasLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            } else if sections.isEmpty {
                emptyState
                    .listRowBackground(Color.clear)
            } else {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.expenses) { expense in
                            NavigationLink(value: expense) {
                                ExpenseRowView(expense: expense,
                                               category: expenseVM.category(for: expense.categoryID))
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    delete(expense)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                .tint(Theme.danger)
                            }
                        }
                    } header: {
                        HStack {
                            Text(Formatters.monthYear(section.month))
                            Spacer()
                            Text(Formatters.currency(section.total))
                        }
                        .font(.subheadline.weight(.semibold))
                        .textCase(nil)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .screenBackground()
        .navigationTitle("History")
        .searchable(text: $searchText,
                    placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search by title")
        .refreshable {
            await expenseVM.refresh()
        }
        .onChange(of: selectedCategoryID) { _ in
            Haptics.selection()
        }
        .animation(.easeInOut(duration: 0.25), value: filtered)
        .alert("Couldn't delete", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if expenseVM.expenses.isEmpty {
            EmptyStateView(systemImage: "tray",
                           title: "No expenses yet",
                           message: "Expenses you add will be listed here, grouped by month.")
        } else {
            EmptyStateView(systemImage: "magnifyingglass",
                           title: "No matches",
                           message: "No expenses match your search or the selected category.")
        }
    }

    private func delete(_ expense: Expense) {
        Task {
            do {
                try await expenseVM.deleteExpense(expense)
            } catch {
                deleteError = error.localizedDescription
                Haptics.error()
            }
        }
    }
}
