import Foundation

struct DailyLog: Identifiable {
    let id = UUID()
    var date: Date = Date()
    var items: [FoodItem] = []

    var totalCalories: Int {
        items.reduce(0) { $0 + $1.calories }
    }
}


