//
//  MainTabView.swift
//  SpendWise
//
//  The signed-in app: four tabs, each with its OWN NavigationStack,
//  so every tab remembers where you were.
//

import SwiftUI

/// The four tabs. (Named AppTab so it doesn't clash with SwiftUI's own `Tab` type in iOS 18.)
enum AppTab: Hashable {
    case home, history, insights, profile
}

struct MainTabView: View {
    /// @State: which tab is selected. Passed to HomeView as a @Binding.
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView(selectedTab: $selectedTab)
                    .expenseDestination()
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(AppTab.home)

            NavigationStack {
                ExpenseHistoryView()
                    .expenseDestination()
            }
            .tabItem { Label("History", systemImage: "list.bullet.rectangle.fill") }
            .tag(AppTab.history)

            NavigationStack {
                InsightsView()
            }
            .tabItem { Label("Insights", systemImage: "chart.bar.fill") }
            .tag(AppTab.insights)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
            .tag(AppTab.profile)
        }
        .tint(Theme.primary)
    }
}

private extension View {
    /// NAVIGATION: tells a NavigationStack what to show when a NavigationLink(value: expense)
    /// is tapped. Declared once at the root of each stack that lists expenses.
    func expenseDestination() -> some View {
        navigationDestination(for: Expense.self) { expense in
            EditExpenseView(expense: expense)
        }
    }
}
