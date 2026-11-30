//
//  InsightsView.swift
//  SpendWise
//
//  ★ Feature 2: Spending Insights
//  Month selector, quick stats, two bar charts and auto-generated insight cards.
//  All numbers come from InsightsViewModel; this view only lays them out.
//

import SwiftUI

struct InsightsView: View {
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @StateObject: this screen CREATES and OWNS its InsightsViewModel.
    /// SwiftUI keeps the same instance alive across redraws (so the chosen month is kept).
    @StateObject private var viewModel = InsightsViewModel()

    var body: some View {
        let report = viewModel.report(expenses: expenseVM.expenses, categories: expenseVM.categories)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Passing the ViewModel to a child → the child uses @ObservedObject.
                MonthSelectorView(viewModel: viewModel)

                statTiles(for: report)

                if report.isEmpty {
                    EmptyStateView(systemImage: "chart.bar.xaxis",
                                   title: "No spending in \(Formatters.monthName(report.month))",
                                   message: "Add expenses for this month and your charts and insights will appear here.")
                        .cardStyle()
                        .transition(.opacity)
                } else {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Spending by category")
                            .font(.headline)
                        CategoryBarChartView(totals: report.categoryTotals)
                    }
                    .cardStyle()

                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text("Daily spending")
                                .font(.headline)
                            Spacer()
                            Label("Average", systemImage: "line.diagonal")
                                .font(.caption)
                                .foregroundStyle(Theme.warning)
                        }
                        DailyBarChartView(dailyTotals: report.dailyTotals, average: report.dailyAverage)
                    }
                    .cardStyle()

                    Text("Insights")
                        .font(.headline)
                        .padding(.top, 4)

                    ForEach(report.insights) { insight in
                        InsightCardView(insight: insight)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
            }
            .padding(Theme.Spacing.xl)
            .animation(.easeInOut(duration: 0.3), value: viewModel.selectedMonth)
        }
        .screenBackground()
        .navigationTitle("Insights")
        .onChange(of: viewModel.selectedMonth) { _ in
            Haptics.selection()
        }
    }

    private func statTiles(for report: InsightsReport) -> some View {
        HStack(spacing: 12) {
            statTile(title: "Spent", value: Formatters.currency(report.total))
            statTile(title: "Per day", value: Formatters.wholeCurrency(report.dailyAverage))
            statTile(title: "Expenses", value: "\(report.transactionCount)")
        }
    }

    private func statTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .cardStyle(padding: 12)
        .accessibilityElement(children: .combine)
    }
}

/// "< November 2026 >" month switcher.
struct MonthSelectorView: View {
    /// @ObservedObject: the ViewModel is OWNED by InsightsView (@StateObject) and passed in.
    /// This child only watches it; it never creates its own copy.
    @ObservedObject var viewModel: InsightsViewModel

    var body: some View {
        HStack {
            Button {
                viewModel.showPreviousMonth()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(Theme.primary.opacity(0.1), in: Circle())
            }
            .accessibilityLabel("Previous month")

            Spacer()

            VStack(spacing: 2) {
                Text(Formatters.monthYear(viewModel.selectedMonth))
                    .font(.headline)
                Text(viewModel.isCurrentMonth ? "This month" : "Past month")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                viewModel.showNextMonth()
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(Theme.primary.opacity(0.1), in: Circle())
            }
            .disabled(!viewModel.canGoToNextMonth)
            .opacity(viewModel.canGoToNextMonth ? 1 : 0.35)
            .accessibilityLabel("Next month")
        }
        .foregroundStyle(Theme.primary)
        .cardStyle(padding: 12)
    }
}
