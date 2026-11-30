//
//  RootView.swift
//  SpendWise
//
//  Decides what to show: a loading screen, the login flow, or the main app.
//  It also starts and stops the live expenses listener when the user signs in or out.
//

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
                // NAVIGATION: NavigationView is used ONLY for the Login / Sign Up flow.
                // The main app uses NavigationStack (one per tab). The two are never
                // nested, because this branch and the .signedIn branch never show together.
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
        // .task runs async work when the view appears (and cancels it if the view goes away).
        .task {
            auth.startListening()              // auto-login: Firebase reports the saved user
            await expenseVM.loadCategories()   // JSON → CategoryStore actor
        }
        // iOS 16 style onChange: start the real-time listener on sign in, stop it on sign out.
        .onChange(of: auth.userID) { uid in
            if let uid {
                expenseVM.startListening(uid: uid)
            } else {
                expenseVM.stopListening()
            }
        }
    }
}

/// Shown for a moment at launch while Firebase checks for a saved login.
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
