import SwiftUI

@main
struct SpendWiseApp: App {

  
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate


    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var expenseViewModel = ExpenseViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(authViewModel)
                .environmentObject(expenseViewModel)
        }
    }
}
