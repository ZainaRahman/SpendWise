
import Foundation
import FirebaseAuth
import FirebaseFirestore


struct AuthService {

    private var auth: Auth { Auth.auth() }
    private var db: Firestore { Firestore.firestore() }

    private func profileDocument(uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }

    func authStateChanges() -> AsyncStream<String?> {
        AsyncStream { continuation in
            let handle = auth.addStateDidChangeListener { _, user in
                continuation.yield(user?.uid)
            }

            continuation.onTermination = { _ in
                Auth.auth().removeStateDidChangeListener(handle)
            }
        }
    }


    func signUp(name: String, email: String, password: String) async throws {
        do {

            let result = try await auth.createUser(withEmail: email, password: password)

            try await profileDocument(uid: result.user.uid).setData([
                "name": name,
                "email": email,
                "monthlyBudget": 0,
                "createdAt": FieldValue.serverTimestamp()   
            ])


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


    func profileUpdates(uid: String) -> AsyncThrowingStream<UserProfile?, Error> {
        let document = profileDocument(uid: uid)

        return AsyncThrowingStream { continuation in
            let registration = document.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(throwing: AppError.from(error))
                    return
                }

                guard let snapshot, snapshot.exists, let data = snapshot.data(with: .estimate) else {
                    continuation.yield(nil)   
                    return
                }
                continuation.yield(Self.makeProfile(uid: uid, data: data))
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }


    func updateMonthlyBudget(_ amount: Double, uid: String) async throws {
        do {
            try await profileDocument(uid: uid).setData(["monthlyBudget": amount], merge: true)
        } catch {
            throw AppError.from(error)
        }
    }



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
