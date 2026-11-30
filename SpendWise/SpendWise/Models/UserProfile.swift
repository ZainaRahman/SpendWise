//
//  UserProfile.swift
//  SpendWise
//
//  The signed-in user's profile document: users/{uid}
//  → { name, email, monthlyBudget, createdAt }
//

import Foundation

struct UserProfile: Identifiable, Equatable {
    /// The Firebase Auth uid. It is also the Firestore document id.
    let id: String
    var name: String
    var email: String
    /// 0 means "no budget set" (Budget Guard is off).
    var monthlyBudget: Double
    var createdAt: Date?

    /// "Rahim Uddin" → "Rahim" (used in the Home greeting).
    var firstName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}
