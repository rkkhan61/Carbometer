import Foundation

struct DailyLog: Identifiable {
    var date: Date = Date()
    /// Stable identity derived from the log's date — avoids spurious ForEach
    /// re-renders that occurred when UUID() was regenerated on every init.
    var id: String { DateFormatters.yyyyMMdd.string(from: date) }
    var items: [FoodItem] = []

    var totalCalories: Int {
        items.reduce(0) { $0 + $1.calories }
    }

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
