//
//  AuthService.swift
//  SpendWise
//
//  Everything about the signed-in ACCOUNT:
//  • Firebase Authentication: sign up, log in, log out, and the auth state listener
//  • the profile document users/{uid} → { name, email, monthlyBudget, createdAt }
//
//  Only the services import Firebase. ViewModels call these methods,
//  and views never talk to Firebase directly (MVVM).
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

/// A struct with no stored properties: every call asks Firebase for its shared
/// Auth / Firestore objects. With no state of its own it is safe to use from any task.
struct AuthService {

    private var auth: Auth { Auth.auth() }
    private var db: Firestore { Firestore.firestore() }

    private func profileDocument(uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }

    // MARK: - Auth state listener

    /// Emits the signed-in user's uid (or nil when signed out) every time it changes,
    /// starting with the current value. This is what gives us AUTO-LOGIN: Firebase
    /// remembers the user in the keychain and reports them as soon as we listen.
    ///
    /// Firebase calls a closure; we forward each value into an AsyncStream so the
    /// ViewModel can simply write `for await uid in stream { ... }`.
    func authStateChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            let handle = auth.addStateDidChangeListener { _, user in
                continuation.yield(user?.uid)
            }
            // When the stream ends (its Task is cancelled), remove the Firebase listener.
            continuation.onTermination = { _ in
                Auth.auth().removeStateDidChangeListener(handle)
            }
        }
    }

    // MARK: - Sign up, log in, log out

    /// Creates the Firebase Auth account, then saves the profile at users/{uid}.
    func signUp(name: String, email: String, password: String) async throws {
        do {
            // async/await: the function pauses here until Firebase answers,
            // without blocking the screen.
            let result = try await auth.createUser(withEmail: email, password: password)

            try await profileDocument(uid: result.user.uid).setData([
                "name": name,
                "email": email,
                "monthlyBudget": 0,
                "createdAt": FieldValue.serverTimestamp()   // the server's clock, not the phone's
            ])

            // Also store the name on the Auth account itself. Not critical, so `try?`.
            let change = result.user.createProfileChangeRequest()
            change.displayName = name
            try? await change.commitChanges()
        } catch {
            throw AppError.from(error)
        }
    }

    func signIn(email: String, password: String) async throws {
        do {
            _ = try await auth.signIn(withEmail: email, password: password)
        } catch {
            throw AppError.from(error)
        }
    }

    func signOut() throws {
        do {
            try auth.signOut()
        } catch {
            throw AppError.from(error)
        }
    }

    // MARK: - Profile document

    /// Real-time listener on users/{uid}. Emits the profile now and again after every
    /// change, e.g. right after a new monthly budget is saved on the Profile screen.
    func profileUpdates(uid: String) -> AsyncThrowingStream<UserProfile?, Error> {
        let document = profileDocument(uid: uid)

        return AsyncThrowingStream { continuation in
            let registration = document.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(throwing: AppError.from(error))
                    return
                }
                // .estimate fills in createdAt while the server timestamp is still pending.
                guard let snapshot, snapshot.exists, let data = snapshot.data(with: .estimate) else {
                    continuation.yield(nil)   // document not written yet (just after sign-up)
                    return
                }
                continuation.yield(Self.makeProfile(uid: uid, data: data))
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }

    /// Saves the monthly budget. `merge: true` only touches this one field, and still
    /// works if the profile document is missing for any reason.
    func updateMonthlyBudget(_ amount: Double, uid: String) async throws {
        do {
            try await profileDocument(uid: uid).setData(["monthlyBudget": amount], merge: true)
        } catch {
            throw AppError.from(error)
        }
    }

    // MARK: - Mapping Firestore → model

    private static func makeProfile(uid: String, data: [String: Any]) -> UserProfile {
        UserProfile(
            id: uid,
            name: data["name"] as? String ?? "",
            email: data["email"] as? String ?? "",
            monthlyBudget: (data["monthlyBudget"] as? NSNumber)?.doubleValue ?? 0,
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue()
        )
    }
}
