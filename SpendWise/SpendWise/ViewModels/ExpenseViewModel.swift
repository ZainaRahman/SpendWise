import SwiftUI

struct MonthSection: Identifiable, Equatable {
    let month: Date
    let expenses: [Expense]

    var id: Date { month }
    var total: Double { expenses.reduce(0) { $0 + $1.amount } }
}

struct ExpenseFormCheck: Equatable {
    var titleError: String?
    var amountError: String?
    var noteError: String?
    var input: ExpenseInput?
}

@MainActor
final class ExpenseViewModel: ObservableObject {
    @Published private(set) var expenses: [Expense] = []
    @Published private(set) var categories: [Category] = []
    @Published private(set) var hasLoaded = false
    @Published var errorMessage: String?
    private let service = ExpenseService()
    private var listenerTask: Task<Void, Never>?
    private var uid: String?

    func loadCategories() async {
        guard categories.isEmpty else { return }
        do {
            categories = try await CategoryStore.shared.loadCategories()
        } catch {
            errorMessage = "Couldn't load categories: \(error.localizedDescription)"
        }
    }

    func category(for id: String) -> Category {
        categories.first { $0.id == id } ?? .unknown(id: id)
    }

    func startListening(uid: String) {
        guard uid != self.uid || listenerTask == nil else { return }
        stopListening()
        self.uid = uid

        listenerTask = Task { [weak self, service] in
            do {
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

    func stopListening() {
        listenerTask?.cancel()
        listenerTask = nil
        uid = nil
        expenses = []
        hasLoaded = false
    }

    private func apply(_ latest: [Expense]) {
        withAnimation(.easeInOut(duration: 0.25)) {
            expenses = latest
        }
        hasLoaded = true
    }

    func refresh() async {
        guard let uid else { return }
        do {
            apply(try await service.fetchExpenses(uid: uid))
        } catch {
            errorMessage = error.localizedDescription
        }
    }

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

    var totalAllTime: Double {
        expenses.reduce(0) { $0 + $1.amount }
    }

    var totalThisMonth: Double {
        total(inMonthOf: Date())
    }

    func total(inMonthOf date: Date) -> Double {
        expenses
            .filter { $0.date.isInSameMonth(as: date) }
            .reduce(0) { $0 + $1.amount }
    }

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

    var recentExpenses: [Expense] {
        Array(expenses.prefix(5))
    }

    func filteredExpenses(searchText: String, categoryID: String?) -> [Expense] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return expenses.filter { expense in
            let matchesCategory = categoryID == nil || expense.categoryID == categoryID
            let matchesSearch = query.isEmpty || expense.title.localizedCaseInsensitiveContains(query)
            return matchesCategory && matchesSearch
        }
    }

    func groupedByMonth(_ list: [Expense]) -> [MonthSection] {
        let groups = Dictionary(grouping: list) { $0.date.startOfMonth }
        return groups.keys
            .sorted(by: >)
            .map { month in
                MonthSection(month: month,
                             expenses: (groups[month] ?? []).sorted { $0.date > $1.date })
            }
    }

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
