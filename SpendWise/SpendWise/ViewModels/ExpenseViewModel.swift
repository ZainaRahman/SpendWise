//
//  ExpenseViewModel.swift
//  SpendWise
//
//  The user's expenses and categories, shared app-wide with .environmentObject().
//  • keeps `expenses` live with a Firestore snapshot listener
//  • add / update / delete through the ExpenseService actor
//  • the totals and lists that Home, History and Budget Guard show
//

import SwiftUI

/// One month of expenses for the History list.
struct MonthSection: Identifiable, Equatable {
    let month: Date            // first day of the month
    let expenses: [Expense]    // newest first

    var id: Date { month }
    var total: Double { expenses.reduce(0) { $0 + $1.amount } }
}

/// Result of checking the Add / Edit form. `input` is non-nil only when everything is valid.
struct ExpenseFormCheck: Equatable {
    var titleError: String?
    var amountError: String?
    var noteError: String?
    var input: ExpenseInput?
}

@MainActor
final class ExpenseViewModel: ObservableObject {

    /// Newest first. Updated automatically by the snapshot listener.
    @Published private(set) var expenses: [Expense] = []
    /// Loaded once from categories.json through the CategoryStore actor.
    @Published private(set) var categories: [Category] = []
    /// False until the first snapshot arrives (so we can show a spinner, not "empty").
    @Published private(set) var hasLoaded = false
    @Published var errorMessage: String?

    private let service = ExpenseService()
    private var listenerTask: Task<Void, Never>?
    private var uid: String?

    // MARK: - Categories (JSON → CategoryStore actor)

    func loadCategories() async {
        guard categories.isEmpty else { return }
        do {
            // `await`: we may wait for the actor while another caller is using it.
            categories = try await CategoryStore.shared.loadCategories()
        } catch {
            errorMessage = "Couldn't load categories: \(error.localizedDescription)"
        }
    }

    /// The category for an id, or a grey placeholder if the id is unknown.
    func category(for id: String) -> Category {
        categories.first { $0.id == id } ?? .unknown(id: id)
    }

    // MARK: - Real-time listener

    /// Starts the live listener for this user. Called by RootView when someone signs in.
    func startListening(uid: String) {
        guard uid != self.uid || listenerTask == nil else { return }
        stopListening()
        self.uid = uid

        listenerTask = Task { [weak self, service] in
            do {
                // The actor hands us a stream; each loop turn is a fresh snapshot.
                let stream = await service.expenseUpdates(uid: uid)
                for try await latest in stream {
                    self?.apply(latest)
                }
            } catch {
                if !Task.isCancelled {
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }

    /// Removes the listener. Called on LOGOUT before signing out of Firebase.
    /// Cancelling the Task ends the AsyncStream, and the stream's onTermination
    /// calls `registration.remove()` on the Firestore listener.
    func stopListening() {
        listenerTask?.cancel()
        listenerTask = nil
        uid = nil
        expenses = []
        hasLoaded = false
    }

    private func apply(_ latest: [Expense]) {
        // withAnimation: rows slide in / out smoothly when the list changes.
        withAnimation(.easeInOut(duration: 0.25)) {
            expenses = latest
        }
        hasLoaded = true
    }

    /// Pull-to-refresh: a one-off read with getDocuments().
    func refresh() async {
        guard let uid else { return }
        do {
            apply(try await service.fetchExpenses(uid: uid))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Create / update / delete (views call these with Task { } or await)

    func addExpense(_ input: ExpenseInput) async throws {
        guard let uid else { throw AppError.notSignedIn }
        try await service.addExpense(input, uid: uid)
        Haptics.success()
    }

    func updateExpense(_ expense: Expense, with input: ExpenseInput) async throws {
        guard let uid else { throw AppError.notSignedIn }
        try await service.updateExpense(id: expense.id, with: input, uid: uid)
        Haptics.success()
    }

    func deleteExpense(_ expense: Expense) async throws {
        guard let uid else { throw AppError.notSignedIn }
        try await service.deleteExpense(id: expense.id, uid: uid)
        Haptics.impact(.medium)
    }

    // MARK: - Totals (Home card, chips, Budget Guard)

    var totalAllTime: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    var totalThisMonth: Double {
        total(inMonthOf: Date())
    }

    /// Total spent in the month that contains `date`.
    func total(inMonthOf date: Date) -> Double {
        expenses
            .filter { $0.date.isInSameMonth(as: date) }
            .reduce(0) { $0 + $1.amount }
    }

    /// One total per category (in categories.json order) for the month that contains `date`.
    func categoryTotals(inMonthOf date: Date) -> [CategoryTotal] {
        let monthExpenses = expenses.filter { $0.date.isInSameMonth(as: date) }
        let monthTotal = monthExpenses.reduce(0) { $0 + $1.amount }
        return categories.map { category in
            let total = monthExpenses
                .filter { $0.categoryID == category.id }
                .reduce(0) { $0 + $1.amount }
            return CategoryTotal(category: category, total: total,
                                 share: monthTotal > 0 ? total / monthTotal : 0)
        }
    }

    /// The latest 5 expenses for "Recent Transactions".
    var recentExpenses: [Expense] {
        Array(expenses.prefix(5))
    }

    // MARK: - History helpers

    /// Search by title and filter by category (nil = all categories).
    func filteredExpenses(searchText: String, categoryID: String?) -> [Expense] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return expenses.filter { expense in
            let matchesCategory = categoryID == nil || expense.categoryID == categoryID
            let matchesSearch = query.isEmpty || expense.title.localizedCaseInsensitiveContains(query)
            return matchesCategory && matchesSearch
        }
    }

    /// Groups expenses by month, newest month first.
    func groupedByMonth(_ list: [Expense]) -> [MonthSection] {
        let groups = Dictionary(grouping: list) { $0.date.startOfMonth }
        return groups.keys
            .sorted(by: >)
            .map { month in
                MonthSection(month: month,
                             expenses: (groups[month] ?? []).sorted { $0.date > $1.date })
            }
    }

    // MARK: - Form validation (pure function: easy to unit test)

    nonisolated static func validateForm(title: String, amountText: String, categoryID: String,
                                         date: Date, note: String) -> ExpenseFormCheck {
        var check = ExpenseFormCheck()
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if cleanTitle.isEmpty {
            check.titleError = "Give this expense a title."
        } else if cleanTitle.count > 60 {
            check.titleError = "Keep the title under 60 characters."
        }

        let amount = Formatters.amount(from: amountText)
        if amount == nil {
            check.amountError = "Enter an amount."
        } else if let amount, amount <= 0 {
            check.amountError = "The amount must be more than 0."
        } else if let amount, amount > 10_000_000 {
            check.amountError = "That amount looks too large."
        }

        if cleanNote.count > 200 {
            check.noteError = "Keep the note under 200 characters."
        }

        if check.titleError == nil, check.amountError == nil, check.noteError == nil, let amount {
            check.input = ExpenseInput(title: cleanTitle, amount: amount, categoryID: categoryID,
                                       date: date, note: cleanNote)
        }
        return check
    }
}
