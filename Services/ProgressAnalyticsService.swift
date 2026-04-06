import Foundation

// MARK: - ProgressAnalytics

struct ProgressAnalytics {
    let days: [DaySummary]       // oldest → newest, always `count` entries
    let daysWithData: Int        // days that had any food logged
    let consistencyPercent: Int  // 0–100
    let currentStreak: Int       // consecutive days ending today with any logged data
    let avgDailyCalories: Int    // average over days that actually had data

    static let empty = ProgressAnalytics(
        days: [],
        daysWithData: 0,
        consistencyPercent: 0,
        currentStreak: 0,
        avgDailyCalories: 0
    )
}

// MARK: - ProgressAnalyticsService

enum ProgressAnalyticsService {

    /// Builds a ProgressAnalytics snapshot from the last `count` days.
    /// Reads from LocalLogStore's in-memory cache — safe to call on the main thread.
    static func compute(goal: Int, count: Int = 7) -> ProgressAnalytics {
        let days = WeeklyLogService.recentDays(count: count)

        let daysWithData = days.filter { !$0.isEmpty }.count
        let consistencyPercent = count > 0
            ? Int(round(Double(daysWithData) / Double(count) * 100))
            : 0

        // Streak: consecutive non-empty days counting back from today (newest end of array)
        let streak = days
            .reversed()
            .prefix(while: { !$0.isEmpty })
            .count

        let activeDays = days.filter { !$0.isEmpty }
        let totalCals = activeDays.reduce(0) { $0 + $1.totalCalories }
        let avgDailyCalories = activeDays.isEmpty ? 0 : totalCals / activeDays.count

        return ProgressAnalytics(
            days: days,
            daysWithData: daysWithData,
            consistencyPercent: consistencyPercent,
            currentStreak: streak,
            avgDailyCalories: avgDailyCalories
        )
    }
}
