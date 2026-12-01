
import Foundation

actor CategoryStore {

    static let shared = CategoryStore()

    private var cachedCategories: [Category]?

    private init() {}


    func loadCategories() throws -> [Category] {
        if let cachedCategories {
            return cachedCategories
        }

        guard let url = Bundle.main.url(forResource: "categories", withExtension: "json") else {
            throw AppError.unknown("categories.json is missing from the app bundle.")
        }

        let data = try Data(contentsOf: url)

        let categories = try JSONDecoder().decode([Category].self, from: data)

        cachedCategories = categories
        return categories
    }
}
