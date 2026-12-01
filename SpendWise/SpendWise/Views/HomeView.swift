import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel
    @Binding var selectedTab: AppTab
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
            .padding(.bottom, 96)
        }
        .screenBackground()
        .refreshable {
            await expenseVM.refresh()
        }
        .toolbar(.hidden, for: .navigationBar)
        .overlay(alignment: .bottomTrailing) {
            addButton
        }
        .sheet(isPresented: $showingAddExpense) {
            NavigationStack {
                AddExpenseView()
            }
            .environmentObject(auth)
            .environmentObject(expenseVM)
        }
    }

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

struct TotalCardView: View {
    let monthTotal: Double
    let allTimeTotal: Double
    let transactionCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Spent this month", systemImage: "calendar")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                Spacer()
                Text(Formatters.monthName(Date()))
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.white.opacity(0.18), in: Capsule())
            }

            Text(Formatters.currency(monthTotal))
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel("Spent this month: \(Formatters.currency(monthTotal))")

            Rectangle()
                .fill(.white.opacity(0.25))
                .frame(height: 1)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("All time")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                    Text(Formatters.currency(allTimeTotal))
                        .font(.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Transactions")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                    Text("\(transactionCount)")
                        .font(.headline)
                }
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(
            ZStack {
                Theme.brandGradient

                Circle()
                    .fill(.white.opacity(0.12))
                    .frame(width: 200, height: 200)
                    .offset(x: 130, y: -80)
                Circle()
                    .fill(.white.opacity(0.07))
                    .frame(width: 150, height: 150)
                    .offset(x: -140, y: 90)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
        .shadow(color: Theme.primary.opacity(0.35), radius: 16, x: 0, y: 10)
    }
}

extension BudgetStatus.Level {
    var color: Color {
        switch self {
        case .onTrack: return Theme.success
        case .nearLimit: return Theme.warning
        case .overBudget: return Theme.danger
        }
    }

    var label: String {
        switch self {
        case .onTrack: return "On track"
        case .nearLimit: return "Careful"
        case .overBudget: return "Over budget"
        }
    }
}

struct BudgetProgressView: View {
    let status: BudgetStatus
    var onSetBudget: () -> Void = {}
    @State private var animatedProgress: Double = 0

    var body: some View {
        Group {
            if status.hasBudget {
                budgetContent
            } else {
                noBudgetContent
            }
        }
        .cardStyle()
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.85).delay(0.15)) {
                animatedProgress = min(status.progress, 1)
            }
        }
        .onChange(of: status.progress) { newValue in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.85)) {
                animatedProgress = min(newValue, 1)
            }
        }
    }

    private var budgetContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Monthly budget", systemImage: "shield.lefthalf.filled")
                    .font(.headline)
                Spacer()
                Text("\(Formatters.percent(status.progress)) · \(status.level.label)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(status.level.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(status.level.color.opacity(0.14), in: Capsule())
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(status.level.color.opacity(0.15))
                    Capsule()
                        .fill(status.level.color)
                        .frame(width: max(proxy.size.width * animatedProgress, animatedProgress > 0 ? 12 : 0))
                }
            }
            .frame(height: 12)
            .animation(.easeInOut(duration: 0.4), value: status.level)
            .accessibilityElement()
            .accessibilityLabel("Budget used")
            .accessibilityValue(Formatters.percent(status.progress))

            HStack {
                Text("\(Formatters.currency(status.spent)) of \(Formatters.currency(status.budget))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(status.remaining >= 0
                     ? "\(Formatters.currency(status.remaining)) left"
                     : "\(Formatters.currency(-status.remaining)) over")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(status.remaining >= 0 ? Color.primary : Theme.danger)
            }

            Divider()

            HStack(spacing: 12) {
                Image(systemName: "calendar.badge.clock")
                    .font(.title3)
                    .foregroundStyle(Theme.primary)
                    .frame(width: 40, height: 40)
                    .background(Theme.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Safe to spend per day")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if status.remaining > 0 {
                        Text("\(Formatters.wholeCurrency(status.dailySafeToSpend)) a day for \(status.daysLeft) more \(status.daysLeft == 1 ? "day" : "days")")
                            .font(.subheadline.weight(.semibold))
                    } else {
                        Text("Budget used up. Try to hold off until next month.")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.danger)
                    }
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var noBudgetContent: some View {
        HStack(spacing: 14) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.title2)
                .foregroundStyle(Theme.primary)
                .frame(width: 48, height: 48)
                .background(Theme.primary.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Turn on Budget Guard")
                    .font(.headline)
                Text("Set a monthly budget to track how much you have left.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Set budget", action: onSetBudget)
                    .font(.subheadline.weight(.semibold))
                    .padding(.top, 2)
            }
        }
    }
}

struct CategorySummaryView: View {
    let totals: [CategoryTotal]
    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(totals) { item in
                HStack(spacing: 10) {
                    CategoryIconView(category: item.category, size: 38)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.category.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Text(Formatters.currency(item.total))
                            .font(.subheadline.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    Spacer(minLength: 0)
                }
                .cardStyle(padding: 12)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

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
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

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
