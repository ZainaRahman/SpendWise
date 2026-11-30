//
//  BudgetProgressView.swift
//  SpendWise
//
//  ★ Budget Guard card on Home: an animated progress bar (spent vs budget),
//  the amount left, and how much is safe to spend per day for the rest of the month.
//  Bar colour: green under 70%, orange 70–99%, red at 100% or more.
//

import SwiftUI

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
    /// Called by the "Set budget" button when no budget is set yet.
    var onSetBudget: () -> Void = {}

    /// @State: the width the bar is currently drawn at. It starts at 0 and is animated
    /// to the real value, so the bar "fills up" when Home appears and when spending changes.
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
        // iOS 16 style onChange: re-animate when an expense is added, edited or deleted.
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

            // The progress bar: a faint track with a coloured capsule on top.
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

struct BudgetProgressView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 16) {
            BudgetProgressView(status: BudgetStatus(budget: 20000, spent: 9000, daysLeft: 12))
            BudgetProgressView(status: BudgetStatus(budget: 20000, spent: 16500, daysLeft: 5))
            BudgetProgressView(status: BudgetStatus(budget: 20000, spent: 21000, daysLeft: 3))
            BudgetProgressView(status: BudgetStatus(budget: 0, spent: 0, daysLeft: 3))
        }
        .padding()
        .screenBackground()
    }
}
