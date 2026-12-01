import Foundation

struct BudgetStatus: Equatable {
    enum Level: Equatable {
        case onTrack
        case nearLimit
        case overBudget
    }

    let budget: Double
    let spent: Double
    let daysLeft: Int

    var hasBudget: Bool { budget > 0 }

    var progress: Double { hasBudget ? spent / budget : 0 }

    var remaining: Double { budget - spent }

    var level: Level {
        if progress >= 1 { return .overBudget }
        if progress >= 0.7 { return .nearLimit }
        return .onTrack
    }

    var dailySafeToSpend: Double {
        guard hasBudget, remaining > 0 else { return 0 }
        return remaining / Double(max(daysLeft, 1))
    }
}

struct BudgetWarning: Equatable {
    enum Severity: Equatable {
        case nearLimit
        case overBudget
    }

    let severity: Severity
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
    @Published var didSave = false
    private let service = AuthService()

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

    private func hideSavedMessageLater() {
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            self?.didSave = false
        }
    }

    nonisolated static func status(budget: Double, spent: Double, today: Date = Date()) -> BudgetStatus {
        BudgetStatus(budget: budget, spent: spent, daysLeft: today.daysLeftInMonth)
    }

    nonisolated static func warning(budget: Double, spentSoFar: Double, adding amount: Double) -> BudgetWarning? {
        guard budget > 0, amount > 0 else { return nil }

        let newProgress = (spentSoFar + amount) / budget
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
