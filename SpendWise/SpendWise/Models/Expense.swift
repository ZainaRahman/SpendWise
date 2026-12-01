
import Foundation

struct Expense: Identifiable, Hashable {

    let id: String
    var title: String
    var amount: Double

    var categoryID: String
    var date: Date
    var note: String
    var createdAt: Date

    var input: ExpenseInput {
        ExpenseInput(title: title, amount: amount, categoryID: categoryID, date: date, note: note)
    }
}
struct ExpenseInput: Equatable {
    var title: String
    var amount: Double
    var categoryID: String
    var date: Date
    var note: String
}
