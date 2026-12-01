import SwiftUI


enum AppTab: Hashable {
    case home, history, profile
}

struct MainTabView: View {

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
                ProfileView()
            }
            .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
            .tag(AppTab.profile)
        }
        .tint(Theme.primary)
    }
}

private extension View {

    func expenseDestination() -> some View {
        navigationDestination(for: Expense.self) { expense in
            EditExpenseView(expense: expense)
        }
    }
}
