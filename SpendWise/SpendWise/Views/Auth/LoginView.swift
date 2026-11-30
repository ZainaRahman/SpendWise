//
//  LoginView.swift
//  SpendWise
//
//  The first screen when nobody is signed in. Shown inside a NavigationView
//  (see RootView), so the "Sign Up" NavigationLink can push SignupView.
//

import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthViewModel

    // @State: the two form fields, local to this screen.
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                AuthHeader(title: "SpendWise", subtitle: "Track every taka, wisely")
                    .padding(.top, 40)

                VStack(spacing: 14) {
                    // TextField inside CustomTextField, bound to our @State with $email.
                    CustomTextField(placeholder: "Email", icon: "envelope.fill", text: $email,
                                    keyboard: .emailAddress, contentType: .emailAddress,
                                    capitalization: .never)

                    // SecureField inside CustomTextField (isSecure: true).
                    CustomTextField(placeholder: "Password", icon: "lock.fill", text: $password,
                                    isSecure: true, contentType: .password)
                        .onSubmit { logIn() }   // Return key on the keyboard logs in
                }

                if let error = auth.errorMessage {
                    MessageBanner(style: .error, message: error)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Loading state: the button shows a spinner while signing in.
                PrimaryButton(title: "Log In", systemImage: "arrow.right", isLoading: auth.isLoading) {
                    logIn()
                }

                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .foregroundStyle(.secondary)
                    // NavigationLink pushes the sign-up screen onto this NavigationView.
                    NavigationLink("Sign Up") {
                        SignupView()
                    }
                    .fontWeight(.semibold)
                }
                .font(.subheadline)
            }
            .padding(.horizontal, Theme.Spacing.xxl)
            .padding(.bottom, Theme.Spacing.xxl)
            .animation(.easeInOut(duration: 0.25), value: auth.errorMessage)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AuthBackground())
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: email) { _ in auth.clearError() }
        .onChange(of: password) { _ in auth.clearError() }
        .onAppear { auth.clearError() }
    }

    private func logIn() {
        hideKeyboard()
        // Task { } runs the async sign-in from this synchronous button action.
        Task { await auth.signIn(email: email, password: password) }
    }
}

/// Logo + app name + tagline, shared by Login and Sign Up.
struct AuthHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 14) {
            AppLogoView(size: 88)
            Text(title)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Page background with a soft brand-coloured glow at the top.
struct AuthBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Theme.background
            Circle()
                .fill(Theme.primary.opacity(0.18))
                .frame(width: 360, height: 360)
                .blur(radius: 90)
                .offset(y: -140)
        }
        .ignoresSafeArea()
    }
}
