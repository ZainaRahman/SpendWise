import Foundation

struct SignupFormErrors: Equatable {
    var name: String?
    var email: String?
    var password: String?
    var confirmPassword: String?

    var isEmpty: Bool {
        name == nil && email == nil && password == nil && confirmPassword == nil
    }
}

@MainActor
final class AuthViewModel: ObservableObject {
    enum SessionState: Equatable {
        case checking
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

    var firstName: String {
        guard let profile, !profile.firstName.isEmpty else { return "there" }
        return profile.firstName
    }

    func startListening() {
        guard authStateTask == nil else { return }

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

    private func listenToProfile(uid: String) {
        stopProfileListener()
        profileTask = Task { [weak self, service] in
            do {
                for try await profile in service.profileUpdates(uid: uid) {
                    self?.profile = profile
                }
            } catch {
                if !Task.isCancelled {
                    self?.errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func stopProfileListener() {
        profileTask?.cancel()
        profileTask = nil
    }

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

    nonisolated static func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9._%+\-]+@[A-Z0-9.\-]+\.[A-Z]{2,}$"#
        return email.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    nonisolated static func validateLogin(email: String, password: String) -> String? {
        if email.isEmpty || password.isEmpty { return "Please enter your email and password." }
        if !isValidEmail(email) { return "That email address doesn't look right." }
        return nil
    }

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
