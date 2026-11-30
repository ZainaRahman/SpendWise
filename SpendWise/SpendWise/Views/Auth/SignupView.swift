//
//  SignupView.swift
//  SpendWise
//
//  Create an account: name, email, password, confirm password.
//  Each field shows its own error after the first "Create Account" tap.
//

import SwiftUI

struct SignupView: View {
    @EnvironmentObject private var auth: AuthViewModel

    /// @Environment(\.dismiss): goes back to LoginView ("Already have an account?").
    @Environment(\.dismiss) private var dismiss

    // @State: form fields and whether to show field errors yet.
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showFieldErrors = false

    /// Re-checked on every redraw, so errors disappear as soon as a field is fixed.
    private var fieldErrors: SignupFormErrors {
        guard showFieldErrors else { return SignupFormErrors() }
        return AuthViewModel.validateSignup(name: name, email: email,
                                            password: password, confirmPassword: confirmPassword)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                AuthHeader(title: "Create account", subtitle: "Start tracking every taka, wisely")
                    .padding(.top, 8)

                VStack(spacing: 14) {
                    CustomTextField(placeholder: "Full name", icon: "person.fill", text: $name,
                                    contentType: .name, capitalization: .words,
                                    errorMessage: fieldErrors.name)

                    CustomTextField(placeholder: "Email", icon: "envelope.fill", text: $email,
                                    keyboard: .emailAddress, contentType: .emailAddress,
                                    capitalization: .never, errorMessage: fieldErrors.email)

                    CustomTextField(placeholder: "Password (min. 6 characters)", icon: "lock.fill",
                                    text: $password, isSecure: true, contentType: .newPassword,
                                    errorMessage: fieldErrors.password)

                    CustomTextField(placeholder: "Confirm password", icon: "lock.rotation",
                                    text: $confirmPassword, isSecure: true, contentType: .newPassword,
                                    errorMessage: fieldErrors.confirmPassword)
                        .onSubmit { createAccount() }
                }

                if let error = auth.errorMessage {
                    MessageBanner(style: .error, message: error)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                PrimaryButton(title: "Create Account", systemImage: "person.badge.plus",
                              isLoading: auth.isLoading) {
                    createAccount()
                }

                HStack(spacing: 4) {
                    Text("Already have an account?")
                        .foregroundStyle(.secondary)
                    Button("Log In") { dismiss() }
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
            }
            .padding(.horizontal, Theme.Spacing.xxl)
            .padding(.bottom, Theme.Spacing.xxl)
            .animation(.easeInOut(duration: 0.25), value: auth.errorMessage)
            .animation(.easeInOut(duration: 0.25), value: showFieldErrors)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(AuthBackground())
        .navigationTitle("Sign Up")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { auth.clearError() }
        .onChange(of: email) { _ in auth.clearError() }
    }

    private func createAccount() {
        hideKeyboard()
        showFieldErrors = true
        guard AuthViewModel.validateSignup(name: name, email: email, password: password,
                                           confirmPassword: confirmPassword).isEmpty else {
            Haptics.warning()
            return
        }
        Task {
            await auth.signUp(name: name, email: email, password: password,
                              confirmPassword: confirmPassword)
        }
    }
}
