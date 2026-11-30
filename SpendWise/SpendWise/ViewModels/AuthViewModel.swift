//
//  AuthViewModel.swift
//  SpendWise
//
//  Owns the login state of the whole app.
//  Created once in SpendWiseApp with @StateObject and shared with every screen
//  through .environmentObject(), so any view can read it with @EnvironmentObject.
//

import Foundation

/// Per-field messages for the sign-up form. nil = that field is fine.
struct SignupFormErrors: Equatable {
    var name: String?
    var email: String?
    var password: String?
    var confirmPassword: String?

    var isEmpty: Bool {
        name == nil && email == nil && password == nil && confirmPassword == nil
    }
}

/// @MainActor: every change to a @Published property happens on the main thread,
/// which SwiftUI requires. ObservableObject + @Published: views redraw when these change.
@MainActor
final class AuthViewModel: ObservableObject {

    enum SessionState: Equatable {
        case checking     // app just opened; waiting for Firebase to say who is signed in
        case signedOut
        case signedIn
    }

    @Published private(set) var sessionState: SessionState = .checking
    @Published private(set) var userID: String?
    @Published private(set) var profile: UserProfile?
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let service = AuthService()
    private var authStateTask: Task<Void, Never>?
    private var profileTask: Task<Void, Never>?

    // MARK: - Values for the screens

    /// "Hi, Rahim 👋" — falls back to "there" until the profile has loaded.
    var firstName: String {
        guard let profile, !profile.firstName.isEmpty else { return "there" }
        return profile.firstName
    }

    // MARK: - Auth state listener (auto-login)

    /// Starts listening to Firebase's auth state. Called once from RootView's `.task`.
    func startListening() {
        guard authStateTask == nil else { return }

        // Task { } starts async work from synchronous code. It inherits @MainActor,
        // so the loop body can safely update @Published properties.
        authStateTask = Task { [weak self, service] in
            for await uid in service.authStateChanges() {
                self?.handleAuthChange(uid: uid)
            }
        }
    }

    private func handleAuthChange(uid: String?) {
        if let uid {
            if uid != userID || profileTask == nil {
                listenToProfile(uid: uid)
            }
            userID = uid
            sessionState = .signedIn
        } else {
            stopProfileListener()
            userID = nil
            profile = nil
            sessionState = .signedOut
        }
    }

    /// Keeps `profile` up to date with users/{uid} in real time.
    private func listenToProfile(uid: String) {
        stopProfileListener()
        profileTask = Task { [weak self, service] in
            do {
                for try await profile in service.profileUpdates(uid: uid) {
                    self?.profile = profile
                }
            } catch {
                // A cancelled Task means we stopped on purpose (logout): not an error.
                if !Task.isCancelled {
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func stopProfileListener() {
        profileTask?.cancel()   // ends the stream → its onTermination removes the Firestore listener
        profileTask = nil
    }

    // MARK: - Actions called by the views

    func signIn(email: String, password: String) async {
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if let problem = Self.validateLogin(email: email, password: password) {
            errorMessage = problem
            Haptics.warning()
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await service.signIn(email: email, password: password)
            // No navigation code needed: the auth listener above switches sessionState
            // to .signedIn and RootView shows the main app.
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    func signUp(name: String, email: String, password: String, confirmPassword: String) async {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Self.validateSignup(name: name, email: email, password: password,
                                  confirmPassword: confirmPassword).isEmpty else {
            errorMessage = "Please fix the highlighted fields."
            Haptics.warning()
            return
        }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await service.signUp(name: name, email: email, password: password)
            Haptics.success()
        } catch {
            errorMessage = error.localizedDescription
            Haptics.error()
        }
    }

    func signOut() {
        // Stop the profile listener BEFORE signing out, so Firestore never reports
        // "permission denied" for a user who is no longer signed in.
        stopProfileListener()
        do {
            try service.signOut()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func clearError() {
        if errorMessage != nil { errorMessage = nil }
    }

    // MARK: - Validation (pure functions: no Firebase, easy to unit test)

    nonisolated static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$"#
        return email.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Returns a message for the first problem, or nil if the login form is fine.
    nonisolated static func validateLogin(email: String, password: String) -> String? {
        if email.isEmpty || password.isEmpty { return "Please enter your email and password." }
        if !isValidEmail(email) { return "That email address doesn't look right." }
        return nil
    }

    /// Checks every sign-up field: not empty, valid email, password ≥ 6, passwords match.
    nonisolated static func validateSignup(name: String, email: String,
                                           password: String, confirmPassword: String) -> SignupFormErrors {
        var errors = SignupFormErrors()
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        if trimmedName.isEmpty {
            errors.name = "Please enter your name."
        }

        if trimmedEmail.isEmpty {
            errors.email = "Please enter your email."
        } else if !isValidEmail(trimmedEmail) {
            errors.email = "Enter a valid email, like name@example.com."
        }

        if password.isEmpty {
            errors.password = "Please choose a password."
        } else if password.count < 6 {
            errors.password = "Password must be at least 6 characters."
        }

        if confirmPassword.isEmpty {
            errors.confirmPassword = "Please type your password again."
        } else if confirmPassword != password {
            errors.confirmPassword = "Passwords don't match."
        }

        return errors
    }
}
