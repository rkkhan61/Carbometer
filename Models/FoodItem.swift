import Foundation

struct FoodItem: Identifiable, Hashable {
    let id: UUID
    var name: String
    var calories: Int

    init(id: UUID = UUID(), name: String, calories: Int) {
        self.id = id
        self.name = name
        self.calories = calories
    }
}
