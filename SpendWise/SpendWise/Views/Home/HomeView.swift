//
//  HomeView.swift
//  SpendWise
//
//  The first tab: greeting, total card, Budget Guard, category chips,
//  recent transactions and the floating "+" button.
//

import SwiftUI

struct HomeView: View {
    /// @EnvironmentObject: shared ViewModels injected once at the root (SpendWiseApp).
    /// Home doesn't create them; it just reads them, and redraws when they change.
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @Binding: the selected tab is owned by MainTabView. Home can change it,
    /// e.g. "Set budget" jumps to the Profile tab.
    @Binding var selectedTab: AppTab

    /// @State: is the Add Expense sheet showing?
    @State private var showingAddExpense = false

    private var budgetStatus: BudgetStatus {
        BudgetViewModel.status(budget: auth.profile?.monthlyBudget ?? 0,
                               spent: expenseVM.totalThisMonth)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

                TotalCardView(monthTotal: expenseVM.totalThisMonth,
                              allTimeTotal: expenseVM.totalAllTime,
                              transactionCount: expenseVM.expenses.count)

                BudgetProgressView(status: budgetStatus) {
                    selectedTab = .profile
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("This month by category")
                        .font(.headline)
                    CategorySummaryView(totals: expenseVM.categoryTotals(inMonthOf: Date()))
                }

                recentTransactions
            }
            .padding(.horizontal, Theme.Spacing.xl)
            .padding(.top, Theme.Spacing.s)
            .padding(.bottom, 96)   // room so the last row isn't hidden behind the + button
        }
        .screenBackground()
        .refreshable {
            await expenseVM.refresh()
        }
        .toolbar(.hidden, for: .navigationBar)   // Home draws its own greeting header
        .overlay(alignment: .bottomTrailing) {
            addButton
        }
        .sheet(isPresented: $showingAddExpense) {
            // A sheet is a separate screen, so it gets its own NavigationStack for its
            // title and Cancel button. This is not nesting: it is a new presentation.
            NavigationStack {
                AddExpenseView()
            }
            .environmentObject(auth)
            .environmentObject(expenseVM)
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Hi, \(auth.firstName) 👋")
                    .font(.title2.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(Formatters.longDay(Date()))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                selectedTab = .profile
            } label: {
                Text(String(auth.firstName.prefix(1)).uppercased())
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Theme.brandGradient, in: Circle())
            }
            .accessibilityLabel("Open profile")
        }
        .padding(.top, Theme.Spacing.s)
    }

    @ViewBuilder
    private var recentTransactions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Transactions")
                    .font(.headline)
                Spacer()
                // NavigationLink(destination:) pushes the full History list onto Home's stack.
                NavigationLink {
                    ExpenseHistoryView()
                } label: {
                    Text("See All")
                        .font(.subheadline.weight(.semibold))
                }
            }

            if !expenseVM.hasLoaded {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
            } else if expenseVM.expenses.isEmpty {
                EmptyStateView(systemImage: "wallet.pass",
                               title: "No expenses yet",
                               message: "Tap + to add your first expense. Your spending summary will show up here.",
                               actionTitle: "Add expense") {
                    showingAddExpense = true
                }
                .cardStyle()
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
            } else {
                VStack(spacing: 0) {
                    ForEach(expenseVM.recentExpenses) { expense in
                        // NavigationLink(value:) → the .navigationDestination(for: Expense.self)
                        // in MainTabView opens EditExpenseView for this expense.
                        NavigationLink(value: expense) {
                            ExpenseRowView(expense: expense, category: expenseVM.category(for: expense.categoryID))
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)
                        .transition(.move(edge: .top).combined(with: .opacity))

                        if expense.id != expenseVM.recentExpenses.last?.id {
                            Divider()
                                .padding(.leading, 58)
                        }
                    }
                }
                .cardStyle(padding: 14)
            }
        }
    }

    private var addButton: some View {
        Button {
            Haptics.impact(.light)
            showingAddExpense = true
        } label: {
            Image(systemName: "plus")
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 60, height: 60)
                .background(Theme.brandGradient, in: Circle())
                .shadow(color: Theme.primary.opacity(0.4), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(PressableButtonStyle())
        .padding(.trailing, Theme.Spacing.xl)
        .padding(.bottom, Theme.Spacing.l)
        .accessibilityLabel("Add expense")
    }
}
