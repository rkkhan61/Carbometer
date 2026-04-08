import Foundation

// MARK: - Models

struct Food101Nutrition: Decodable {
    let calories: Int
    let protein: Double
    let carbs: Double
    let fats: Double
}

struct Food101Entry: Decodable, Identifiable {
    let id: String
    let label: String
    let image: String
    let category: String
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

    /// Human-readable category label (underscores → spaces, title-cased).
    var categoryDisplay: String {
        category
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { $0.capitalized }
            .joined(separator: " ")
    }

    /// Representative emoji for the food category.
    var categoryEmoji: String {
        let c = category.lowercased()
        if c.contains("dessert") || c.contains("cake") || c.contains("pie") { return "🍰" }
        if c.contains("sushi") || c.contains("japanese") || c.contains("seafood") { return "🍣" }
        if c.contains("meat") || c.contains("beef") || c.contains("pork") || c.contains("chicken") { return "🥩" }
        if c.contains("salad") { return "🥗" }
        if c.contains("soup") || c.contains("stew") { return "🍲" }
        if c.contains("pasta") || c.contains("noodle") { return "🍝" }
        if c.contains("pizza") { return "🍕" }
        if c.contains("burger") || c.contains("handheld") || c.contains("sandwich") { return "🍔" }
        if c.contains("bread") || c.contains("baked") { return "🍞" }
        if c.contains("breakfast") { return "🥞" }
        if c.contains("side") || c.contains("appetizer") { return "🥙" }
        if c.contains("drink") || c.contains("beverage") { return "🥤" }
        if c.contains("rice") { return "🍚" }
        if c.contains("egg") { return "🍳" }
        return "🍽️"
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
            let url = Bundle.main.url(forResource: "food101", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let decoded = try? JSONDecoder().decode([Food101Entry].self, from: data)
        else {
            entries = []
            return
        }
        entries = decoded
    }

    /// All entries in the database.
    var all: [Food101Entry] { entries }

    /// Returns up to 6 entries whose label contains the query (case-insensitive).
    func search(query: String) -> [Food101Entry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return entries
            .filter { $0.label.lowercased().contains(q) }
            .prefix(6)
            .map { $0 }
    }

    /// Returns all entries matching query (no limit). Returns all entries when query is empty.
    func searchAll(query: String) -> [Food101Entry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return entries }
        return entries.filter { $0.label.lowercased().contains(q) }
    }

    /// Exact case-insensitive label lookup.
    func lookup(label: String) -> Food101Entry? {
        entries.first { $0.label.lowercased() == label.lowercased() }
    }
}
