//
//  ExpenseHistoryView.swift
//  SpendWise
//
//  Every expense, grouped by month (newest first), with a search bar,
//  a segmented category filter, swipe to delete and tap to edit.
//

import SwiftUI

struct ExpenseHistoryView: View {
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @State: what's typed in the search bar (.searchable writes to it).
    @State private var searchText = ""
    /// @State: the chosen segment in the category filter ("all" = no filter).
    @State private var selectedCategoryID = Self.allID
    /// @State: shown in an alert if a swipe-delete fails.
    @State private var deleteError: String?

    private static let allID = "all"

    var body: some View {
        // Work these out once per redraw (a `let` is allowed inside a ViewBuilder).
        let filtered = expenseVM.filteredExpenses(
            searchText: searchText,
            categoryID: selectedCategoryID == Self.allID ? nil : selectedCategoryID
        )
        let sections = expenseVM.groupedByMonth(filtered)

        List {
            Section {
                // Segmented Picker as a category filter. Options come from categories.json.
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
                            // Tap → EditExpenseView via .navigationDestination(for: Expense.self).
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
                                .tint(Theme.danger)   // red, even though the app tint is indigo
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
        .scrollContentBackground(.hidden)   // iOS 16: lets our background show through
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

    /// Swipe-to-delete. The listener removes the row as soon as Firestore deletes it.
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
