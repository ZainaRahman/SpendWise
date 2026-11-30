//
//  Expense.swift
//  SpendWise
//
//  One spending record. Stored in Firestore at users/{uid}/expenses/{expenseId}
//  with the fields { title, amount, category, date, note, createdAt }.
//
//  Models are plain Swift: no Firebase import. ExpenseService converts between
//  Firestore documents and these structs, so the rest of the app never sees Firebase types.
//

import Foundation

struct Expense: Identifiable, Hashable {
    /// The Firestore document id.
    let id: String
    var title: String
    var amount: Double
    /// Matches a category `id` from categories.json, e.g. "food".
    var categoryID: String
    var date: Date
    var note: String
    var createdAt: Date

    /// The editable part of this expense (used to pre-fill the Edit screen).
    var input: ExpenseInput {
        ExpenseInput(title: title, amount: amount, categoryID: categoryID, date: date, note: note)
    }
}

/// What the user fills in on the Add / Edit form.
/// Kept separate from `Expense` because a brand-new expense has no id or createdAt yet.
struct ExpenseInput: Equatable {
    var title: String
    var amount: Double
    var categoryID: String
    var date: Date
    var note: String
}
