//
//  SpendWiseApp.swift
//  SpendWise
//
//  The app's entry point (@main).
//  Creates the two app-wide ViewModels and shares them with every screen.
//

import SwiftUI

@main
struct SpendWiseApp: App {

    /// Connects AppDelegate, which calls FirebaseApp.configure() at launch.
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    /// @StateObject: the App CREATES and OWNS these ViewModels. SwiftUI keeps the
    /// same instances alive for as long as the app runs.
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var expenseViewModel = ExpenseViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                // Inject them into the environment. Any view below can now read them
                // with @EnvironmentObject, without passing them through every init.
                .environmentObject(authViewModel)
                .environmentObject(expenseViewModel)
        }
    }
}
