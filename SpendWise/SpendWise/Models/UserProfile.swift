
import Foundation

struct UserProfile: Identifiable, Equatable {
    let id: String
    var name: String
    var email: String

    var monthlyBudget: Double
    var createdAt: Date?

    var firstName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}
