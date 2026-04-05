import Foundation

struct FoodItem: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var calories: Int
    var protein: Double
    var carbs: Double
    var fats: Double

    init(
        id: UUID = UUID(),
        name: String,
        calories: Int,
        protein: Double = 0,
        carbs: Double = 0,
        fats: Double = 0
    ) {
        self.id = id
        self.name = name
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fats = fats
    }
}
