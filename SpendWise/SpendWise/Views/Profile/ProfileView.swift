//
//  ProfileView.swift
//  SpendWise
//
//  Name, email, the monthly budget setting (★ Budget Guard) and logout.
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    /// @StateObject: Profile CREATES and OWNS the BudgetViewModel. It is passed to
    /// BudgetSettingCard below, which observes it with @ObservedObject.
    @StateObject private var budgetVM = BudgetViewModel()

    /// @State: the budget text being typed. Passed down as a @Binding.
    @State private var budgetText = ""
    @State private var showLogoutConfirmation = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                profileHeader

                BudgetSettingCard(viewModel: budgetVM,
                                  budgetText: $budgetText,
                                  currentBudget: auth.profile?.monthlyBudget ?? 0) {
                    hideKeyboard()
                    Task { await budgetVM.saveBudget(text: budgetText, uid: auth.userID) }
                }

                statsCard

                Button(role: .destructive) {
                    showLogoutConfirmation = true
                } label: {
                    Label("Log Out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.bordered)
                .tint(Theme.danger)

                Text("SpendWise 1.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(Theme.Spacing.xl)
        }
        .scrollDismissesKeyboard(.interactively)
        .screenBackground()
        .navigationTitle("Profile")
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { hideKeyboard() }
            }
        }
        .onAppear { fillBudgetText() }
        // iOS 16 onChange: when the saved budget changes in Firestore, show the new value.
        .onChange(of: auth.profile?.monthlyBudget) { _ in fillBudgetText() }
        .confirmationDialog("Log out of SpendWise?", isPresented: $showLogoutConfirmation,
                            titleVisibility: .visible) {
            Button("Log Out", role: .destructive) { logOut() }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Pieces

    private var profileHeader: some View {
        VStack(spacing: 10) {
            Text(String((auth.profile?.name ?? "?").prefix(1)).uppercased())
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 84, height: 84)
                .background(Theme.brandGradient, in: Circle())
                .shadow(color: Theme.primary.opacity(0.3), radius: 12, x: 0, y: 6)
                .accessibilityHidden(true)

            Text(auth.profile?.name ?? "Loading…")
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)

            Label(auth.profile?.email ?? "", systemImage: "envelope.fill")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }

    private var statsCard: some View {
        VStack(spacing: 0) {
            statRow(icon: "list.bullet.rectangle", title: "Expenses recorded",
                    value: "\(expenseVM.expenses.count)")
            Divider().padding(.leading, 44)
            statRow(icon: "sum", title: "Spent all time",
                    value: Formatters.currency(expenseVM.totalAllTime))
            if let createdAt = auth.profile?.createdAt {
                Divider().padding(.leading, 44)
                statRow(icon: "calendar", title: "Member since",
                        value: Formatters.monthYear(createdAt))
            }
        }
        .cardStyle(padding: 14)
    }

    private func statRow(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .foregroundStyle(Theme.primary)
                .frame(width: 30)
                .accessibilityHidden(true)
            Text(title)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Actions

    private func fillBudgetText() {
        let budget = auth.profile?.monthlyBudget ?? 0
        budgetText = budget > 0 ? Formatters.plainAmount(budget) : ""
    }

    private func logOut() {
        // Remove the Firestore listener FIRST, then sign out (see ExpenseViewModel.stopListening).
        expenseVM.stopListening()
        auth.signOut()
        Haptics.impact(.medium)
    }
}

/// The "Monthly budget" card.
private struct BudgetSettingCard: View {
    /// @ObservedObject: the ViewModel comes from the parent (ProfileView owns it with
    /// @StateObject). We observe it so the spinner and messages update here.
    @ObservedObject var viewModel: BudgetViewModel

    /// @Binding: the typed text belongs to ProfileView's @State.
    @Binding var budgetText: String

    let currentBudget: Double
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Monthly budget", systemImage: "shield.lefthalf.filled")
                    .font(.headline)
                Spacer()
                Text(currentBudget > 0 ? Formatters.currency(currentBudget) : "Not set")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(currentBudget > 0 ? Theme.primary : .secondary)
            }

            Text("Budget Guard warns you before an expense takes you past 80% or 100% of this amount. Leave it empty to turn it off.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            AmountInputView(title: "New monthly budget", amountText: $budgetText)

            if let error = viewModel.errorMessage {
                MessageBanner(style: .error, message: error)
                    .transition(.opacity)
            } else if viewModel.didSave {
                MessageBanner(style: .success, message: "Budget saved.")
                    .transition(.move(edge: .top).combined(with: .opacity))
            }

            PrimaryButton(title: "Save Budget", systemImage: "checkmark", isLoading: viewModel.isSaving,
                          action: onSave)
        }
        .cardStyle()
        .animation(.easeInOut(duration: 0.25), value: viewModel.didSave)
        .animation(.easeInOut(duration: 0.25), value: viewModel.errorMessage)
        // Hide the old "saved" / error message as soon as the user edits the value again.
        .onChange(of: budgetText) { _ in
            viewModel.didSave = false
            viewModel.errorMessage = nil
        }
    }
}
