import Foundation

struct DailyLog: Identifiable {
    let id = UUID()
    var date: Date = Date()
    var items: [FoodItem] = []

    var totalCalories: Int {
        items.reduce(0) { $0 + $1.calories }
    }

    // macro totals
    var totalProtein: Double {
        items.reduce(0) { $0 + $1.protein }
    }

    var totalCarbs: Double {
        items.reduce(0) { $0 + $1.carbs }
    }

    var totalFats: Double {
        items.reduce(0) { $0 + $1.fats }
    }
}
