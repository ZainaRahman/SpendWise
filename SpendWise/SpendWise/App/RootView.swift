import SwiftUI

struct RootView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @EnvironmentObject private var expenseVM: ExpenseViewModel

    var body: some View {
        ZStack {
            switch auth.sessionState {
            case .checking:
                LaunchView()
                    .transition(.opacity)

            case .signedOut:
                NavigationView {
                    LoginView()
                }
                .navigationViewStyle(.stack)
                .transition(.opacity)

            case .signedIn:
                MainTabView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: auth.sessionState)
        .task {
            auth.startListening()
            await expenseVM.loadCategories()
        }
        .onChange(of: auth.userID) { uid in
            if let uid {
                expenseVM.startListening(uid: uid)
            } else {
                expenseVM.stopListening()
            }
        }
    }
}

private struct LaunchView: View {
    var body: some View {
        VStack(spacing: 18) {
            AppLogoView(size: 96)
            Text("SpendWise")
                .font(.system(.title, design: .rounded).weight(.bold))
            ProgressView()
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AuthBackground())
    }
}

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
