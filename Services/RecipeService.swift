import Foundation

// MARK: - Model

struct RecipeEntry: Decodable, Identifiable {
    let id: String
    let description: String
    let servings: Int
    let prepMinutes: Int
    let cookMinutes: Int
    let ingredients: [String]
    let steps: [String]
}

// MARK: - Service

final class RecipeService {
    static let shared = RecipeService()
    private let byID: [String: RecipeEntry]

    private init() {
        guard
            let url  = Bundle.main.url(forResource: "recipes", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let list = try? JSONDecoder().decode([RecipeEntry].self, from: data)
        else {
            byID = [:]
            return
        }
        byID = Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }

    func recipe(for id: String) -> RecipeEntry? { byID[id] }
}
