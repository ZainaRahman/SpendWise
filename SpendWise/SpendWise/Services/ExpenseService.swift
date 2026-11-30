//
//  ExpenseService.swift
//  SpendWise
//
//  All Firestore reads and writes for expenses.
//  Path: users/{uid}/expenses/{expenseId}
//  Fields: { title, amount, category, date, note, createdAt }
//

import Foundation
import FirebaseFirestore

/// ACTOR: only one task at a time can run code inside an actor.
///
/// Why an actor here?
/// The ExpenseViewModel can start several Firestore jobs at once: a swipe-delete
/// while a save is still running, a pull-to-refresh, and the live listener.
/// The actor's own state (`db`, created lazily) is shared by all of them. Because
/// an actor runs one job at a time, that state can never be touched by two threads
/// at once. A plain class would need locks to be this safe. Every call from outside
/// needs `await`, which also makes "this may take a moment" visible in the code.
actor ExpenseService {

    /// Created the first time it is needed, which is always after FirebaseApp.configure().
    /// A `lazy var` is not thread-safe in a class; inside an actor it is.
    private lazy var db: Firestore = Firestore.firestore()

    private func expensesCollection(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("expenses")
    }

    // MARK: - Real-time listener

    /// A live list of the user's expenses, newest first.
    ///
    /// Firestore's snapshot listener calls a closure every time the data changes.
    /// We bridge that closure into an AsyncThrowingStream so the ViewModel can read it
    /// with `for try await`. Cancelling the ViewModel's Task ends the stream, and
    /// `onTermination` then removes the Firestore listener (this happens on logout).
    func expenseUpdates(uid: String) -> AsyncThrowingStream<[Expense], Error> {
        let query = expensesCollection(uid: uid).order(by: "date", descending: true)

        return AsyncThrowingStream { continuation in
            let registration = query.addSnapshotListener { snapshot, error in
                if let error {
                    continuation.finish(throwing: AppError.from(error))
                    return
                }
                let expenses = snapshot?.documents.compactMap(ExpenseService.makeExpense(from:)) ?? []
                continuation.yield(expenses)
            }
            continuation.onTermination = { _ in
                registration.remove()
            }
        }
    }

    // MARK: - One-off read (pull to refresh)

    func fetchExpenses(uid: String) async throws -> [Expense] {
        do {
            let snapshot = try await expensesCollection(uid: uid)
                .order(by: "date", descending: true)
                .getDocuments()
            return snapshot.documents.compactMap(ExpenseService.makeExpense(from:))
        } catch {
            throw AppError.from(error)
        }
    }

    // MARK: - Create, update, delete

    /// Adds a new expense and returns its new document id.
    @discardableResult
    func addExpense(_ input: ExpenseInput, uid: String) async throws -> String {
        var data = Self.firestoreData(from: input)
        data["createdAt"] = FieldValue.serverTimestamp()
        do {
            let reference = try await expensesCollection(uid: uid).addDocument(data: data)
            return reference.documentID
        } catch {
            throw AppError.from(error)
        }
    }

    /// Changes the editable fields of an existing expense (createdAt stays the same).
    func updateExpense(id: String, with input: ExpenseInput, uid: String) async throws {
        do {
            try await expensesCollection(uid: uid).document(id).updateData(Self.firestoreData(from: input))
        } catch {
            throw AppError.from(error)
        }
    }

    func deleteExpense(id: String, uid: String) async throws {
        do {
            try await expensesCollection(uid: uid).document(id).delete()
        } catch {
            throw AppError.from(error)
        }
    }

    // MARK: - Mapping between Firestore and the Expense model
    // `static` members of an actor are not isolated, so the listener closure can call them.

    private static func firestoreData(from input: ExpenseInput) -> [String: Any] {
        [
            "title": input.title,
            "amount": input.amount,
            "category": input.categoryID,
            "date": Timestamp(date: input.date),
            "note": input.note
        ]
    }

    /// Returns nil for a document that is missing a required field, so one bad
    /// document can never crash the list.
    static func makeExpense(from document: QueryDocumentSnapshot) -> Expense? {
        // .estimate: a just-added expense has no server createdAt yet; use a local estimate.
        let data = document.data(with: .estimate)

        guard let title = data["title"] as? String,
              let amount = (data["amount"] as? NSNumber)?.doubleValue,
              let category = data["category"] as? String,
              let date = (data["date"] as? Timestamp)?.dateValue() else {
            return nil
        }

        return Expense(
            id: document.documentID,
            title: title,
            amount: amount,
            categoryID: category,
            date: date,
            note: data["note"] as? String ?? "",
            createdAt: (data["createdAt"] as? Timestamp)?.dateValue() ?? date
        )
    }
}
