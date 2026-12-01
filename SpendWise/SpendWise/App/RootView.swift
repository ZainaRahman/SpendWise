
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
