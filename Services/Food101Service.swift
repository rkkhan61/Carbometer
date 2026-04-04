import Foundation

// MARK: - Models

struct Food101Nutrition: Decodable {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fats: Double
}

struct Food101Entry: Decodable, Identifiable {
    var id: String { label }
    let label: String
    let small: Food101Nutrition
    let medium: Food101Nutrition
    let large: Food101Nutrition

    func nutrition(for portion: PortionSize) -> Food101Nutrition {
        switch portion {
        case .small:  return small
        case .medium: return medium
        case .large:  return large
        }
    }
}

enum PortionSize: String, CaseIterable, Identifiable {
    case small  = "Small"
    case medium = "Medium"
    case large  = "Large"
    var id: String { rawValue }
}

// MARK: - Service

final class Food101Service {
    static let shared = Food101Service()

    private let entries: [Food101Entry]

    private init() {
        guard
            let url = Bundle.main.url(forResource: "food101_nutrition", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([Food101Entry].self, from: data)
        else {
            entries = []
            return
        }
        entries = decoded
    }

    /// Returns entries whose label contains the query (case-insensitive). Max 6 results.
    func search(query: String) -> [Food101Entry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return entries
            .filter { $0.label.lowercased().contains(q) }
            .prefix(6)
            .map { $0 }
    }

    /// Exact case-insensitive label lookup.
    func lookup(label: String) -> Food101Entry? {
        entries.first { $0.label.lowercased() == label.lowercased() }
    }
}
