
import Foundation
import FirebaseFirestore

actor ExpenseService {

    private lazy var db: Firestore = Firestore.firestore()

    private func expensesCollection(uid: String) -> CollectionReference {
        db.collection("users").document(uid).collection("expenses")
    }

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



    private static func firestoreData(from input: ExpenseInput) -> [String: Any] {
        [
            "title": input.title,
            "amount": input.amount,
            "category": input.categoryID,
            "date": Timestamp(date: input.date),
            "note": input.note
        ]
    }


    static func makeExpense(from document: QueryDocumentSnapshot) -> Expense? {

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
