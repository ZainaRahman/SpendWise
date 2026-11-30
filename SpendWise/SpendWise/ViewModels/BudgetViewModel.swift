//
//  BudgetViewModel.swift
//  SpendWise
//
//  ★ Feature 1: Monthly Budget Guard
//  • saves the monthly budget to users/{uid} (Profile screen)
//  • works out progress, colour, remaining and the daily safe-to-spend amount
//  • decides when adding an expense needs a warning (80% / 100%)
//

import Foundation

/// A snapshot of "how am I doing this month?". Pure values, no Firebase.
struct BudgetStatus: Equatable {

    /// green (< 70%), orange (70–99%), red (≥ 100%)
    enum Level: Equatable {
        case onTrack
        case nearLimit
        case overBudget
    }

    let budget: Double
    let spent: Double
    /// Days left in the month, counting today.
    let daysLeft: Int

    var hasBudget: Bool { budget > 0 }

    /// 0.92 means 92%. Can go above 1 when over budget.
    var progress: Double { hasBudget ? spent / budget : 0 }

    /// Negative when over budget.
    var remaining: Double { budget - spent }

    var level: Level {
        if progress >= 1 { return .overBudget }
        if progress >= 0.7 { return .nearLimit }
        return .onTrack
    }

    /// (budget − spent) ÷ days left in the month. Never below 0.
    var dailySafeToSpend: Double {
        guard hasBudget, remaining > 0 else { return 0 }
        return remaining / Double(max(daysLeft, 1))
    }
}

/// The warning shown before saving an expense that pushes the month to 80% or more.
struct BudgetWarning: Equatable {
    enum Severity: Equatable {
        case nearLimit   // 80–99%
        case overBudget  // 100% or more
    }

    let severity: Severity
    /// The month's usage AFTER this expense, e.g. 92.
    let percent: Int

    var title: String {
        severity == .overBudget ? "Over budget" : "Close to your budget"
    }

    var message: String {
        switch severity {
        case .nearLimit:
            return "This will put you at \(percent)% of your monthly budget."
        case .overBudget:
            return "This will put you at \(percent)% of your monthly budget, over your limit."
        }
    }
}

@MainActor
final class BudgetViewModel: ObservableObject {

    @Published private(set) var isSaving = false
    @Published var errorMessage: String?
    /// Shows a green "Budget saved" message for a moment after saving.
    @Published var didSave = false

    private let service = AuthService()

    /// Validates the typed budget and saves it to Firestore.
    /// An empty field or 0 turns Budget Guard off.
    func saveBudget(text: String, uid: String?) async {
        guard let uid else {
            errorMessage = AppError.notSignedIn.localizedDescription
            return
        }

        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount: Double
        if trimmed.isEmpty {
            amount = 0
        } else if let parsed = Formatters.amount(from: trimmed), parsed >= 0, parsed <= 100_000_000 {
            amount = parsed
        } else {
            errorMessage = "Enter a budget between 0 and 100,000,000."
            Haptics.warning()
            return
        }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await service.updateMonthlyBudget(amount, uid: uid)
            didSave = true
            Haptics.success()
            hideSavedMessageLater()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    /// Hides "Budget saved." after 2.5 seconds. Task.sleep pauses without blocking the UI.
    private func hideSavedMessageLater() {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            self?.didSave = false
        }
    }

    // MARK: - Pure maths (nonisolated + static: no state, easy to unit test)

    nonisolated static func status(budget: Double, spent: Double, today: Date = Date()) -> BudgetStatus {
        BudgetStatus(budget: budget, spent: spent, daysLeft: today.daysLeftInMonth)
    }

    /// Returns a warning when `spentSoFar + amount` reaches 80% or more of the budget.
    /// Example: budget 10,000, spent 8,500, adding 700 → 92% → "This will put you at 92%…"
    nonisolated static func warning(budget: Double, spentSoFar: Double, adding amount: Double) -> BudgetWarning? {
        guard budget > 0, amount > 0 else { return nil }

        let newProgress = (spentSoFar + amount) / budget
        // Round down so 99.7% never shows as "100%" while still under the limit.
        let percent = Int((newProgress * 100).rounded(.down))

        if newProgress >= 1 {
            return BudgetWarning(severity: .overBudget, percent: percent)
        }
        if newProgress >= 0.8 {
            return BudgetWarning(severity: .nearLimit, percent: percent)
        }
        return nil
    }
}
