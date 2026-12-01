import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                AuthHeader(title: "SpendWise", subtitle: "Track every taka, wisely")
                    .padding(.top, 40)

                VStack(spacing: 14) {
                    CustomTextField(placeholder: "Email", icon: "envelope.fill", text: $email,
                                    keyboard: .emailAddress, contentType: .emailAddress,
                                    capitalization: .never)

                    CustomTextField(placeholder: "Password", icon: "lock.fill", text: $password,
                                    isSecure: true, contentType: .password)
                        .onSubmit { logIn() }
                }

                if let error = auth.errorMessage {
                    MessageBanner(style: .error, message: error)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                PrimaryButton(title: "Log In", systemImage: "arrow.right", isLoading: auth.isLoading) {
                    logIn()
                }

                HStack(spacing: 4) {
                    Text("Don't have an account?")
                        .foregroundStyle(.secondary)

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

        Task { await auth.signIn(email: email, password: password) }
    }
}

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

struct SignupView: View {
    @EnvironmentObject private var auth: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showFieldErrors = false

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
