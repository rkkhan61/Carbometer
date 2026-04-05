import Foundation

// Summary of a single day's nutrition totals.
// Used by the mini calendar strip and future chart screens.
struct DaySummary {
    let date: Date
    let dateString: String      // yyyy-MM-dd — matches LocalLogStore keys
    let totalCalories: Int
    let totalProtein: Double
    let totalCarbs: Double
    let totalFats: Double

    var isEmpty: Bool {
        totalCalories == 0 && totalProtein == 0 && totalCarbs == 0 && totalFats == 0
    }
}

enum WeeklyLogService {

    /// Returns `count` daily summaries ending today, oldest first.
    ///
    /// Index 0  = `count - 1` days ago  (oldest)
    /// Index n-1 = today                (newest)
    ///
    /// `count` defaults to 7. Pass 30 when building the monthly chart.
    static func recentDays(count: Int = 7) -> [DaySummary] {
        let calendar = Calendar.current
        let store = LocalLogStore.shared

        // Build from (count-1) daysAgo down to 0 so the result is oldest → newest
        return (0..<count)
            .reversed()
            .map { daysAgo -> DaySummary in
                let date = calendar.date(byAdding: .day, value: -daysAgo, to: Date()) ?? Date()
                let key = store.dateKey(for: date)
                let items = store.loadItems(for: key)
                return DaySummary(
                    date: date,
                    dateString: key,
                    totalCalories: items.reduce(0)   { $0 + $1.calories },
                    totalProtein:  items.reduce(0.0) { $0 + $1.protein  },
                    totalCarbs:    items.reduce(0.0) { $0 + $1.carbs    },
                    totalFats:     items.reduce(0.0) { $0 + $1.fats     }
                )
            }
    }

    /// Convenience: the last 7 days (most common call site).
    static func last7Days() -> [DaySummary] { recentDays(count: 7) }
}
