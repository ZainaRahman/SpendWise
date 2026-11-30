//
//  CategoryStore.swift
//  SpendWise
//
//  Reads Resources/categories.json ONCE, decodes it with JSONDecoder,
//  and keeps the result in memory for everyone who asks later.
//

import Foundation

/// ACTOR: an actor is like a class, but it runs only one task at a time inside it.
///
/// Why an actor here?
/// Home, Add Expense, History and Insights can all ask for the categories at about
/// the same moment, from different tasks. `cachedCategories` is shared, changeable
/// state. The actor makes sure two callers can never read and write it at the same
/// time (no data race), so the JSON file is decoded exactly once and every caller
/// gets the same cached array. Callers must use `await`, because they may have to
/// wait for their turn.
actor CategoryStore {

    /// One shared store for the whole app.
    static let shared = CategoryStore()

    /// nil until the JSON has been loaded the first time.
    private var cachedCategories: [Category]?

    private init() {}

    /// Returns the categories, loading and decoding the JSON file only on the first call.
    func loadCategories() throws -> [Category] {
        if let cachedCategories {
            return cachedCategories
        }

        guard let url = Bundle.main.url(forResource: "categories", withExtension: "json") else {
            throw AppError.unknown("categories.json is missing from the app bundle.")
        }

        let data = try Data(contentsOf: url)
        // JSON parsing: [ { "id", "name", "icon", "colorHex" }, ... ] → [Category]
        let categories = try JSONDecoder().decode([Category].self, from: data)

        cachedCategories = categories
        return categories
    }
}
