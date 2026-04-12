import Testing
import Foundation
@testable import Carbometer

// MARK: - DailyLog

struct DailyLogTests {

    @Test func emptyLogHasZeroTotals() {
        let log = DailyLog()
        #expect(log.totalCalories == 0)
        #expect(log.totalProtein  == 0)
        #expect(log.totalCarbs    == 0)
        #expect(log.totalFats     == 0)
    }

    @Test func totalsAggregateMultipleItems() {
        let log = DailyLog(items: [
            FoodItem(name: "A", calories: 200, protein: 10, carbs: 20, fats: 5),
            FoodItem(name: "B", calories: 300, protein: 15, carbs: 30, fats: 8)
        ])
        #expect(log.totalCalories == 500)
        #expect(log.totalProtein  == 25)
        #expect(log.totalCarbs    == 50)
        #expect(log.totalFats     == 13)
    }

    @Test func singleItemTotalsMatchItem() {
        let item = FoodItem(name: "Egg", calories: 78, protein: 6, carbs: 0.6, fats: 5)
        let log = DailyLog(items: [item])
        #expect(log.totalCalories == 78)
        #expect(log.totalProtein  == 6)
        #expect(log.totalCarbs    == 0.6)
        #expect(log.totalFats     == 5)
    }

    @Test func idMatchesDateFormatter() {
        let log = DailyLog()
        #expect(log.id == DateFormatters.yyyyMMdd.string(from: log.date))
    }
}

// MARK: - UserGoals

struct UserGoalsTests {

    // 2000 kcal → protein = Int(2000 * 0.30 / 4) = 150
    //           → carbs   = Int(2000 * 0.45 / 4) = 225
    //           → fat     = Int(2000 * 0.25 / 9) = 55
    @Test func derivedGoalsApplyStandardSplit() {
        let goals = UserGoals(dailyCalorieGoal: 2000)
        #expect(goals.derivedProteinGoal == 150)
        #expect(goals.derivedCarbsGoal   == 225)
        #expect(goals.derivedFatGoal     == 55)
    }

    @Test func derivedGoalsFloorAtOne() {
        let goals = UserGoals(dailyCalorieGoal: 0)
        #expect(goals.derivedProteinGoal >= 1)
        #expect(goals.derivedCarbsGoal   >= 1)
        #expect(goals.derivedFatGoal     >= 1)
    }

    @Test func effectiveGoalsUseDerivedInAutoMode() {
        // Manual values set but useManualMacros = false → derived wins
        var goals = UserGoals(dailyCalorieGoal: 2000)
        goals.useManualMacros = false
        goals.proteinGoal = 300
        goals.carbsGoal   = 400
        goals.fatGoal     = 100
        #expect(goals.effectiveProteinGoal == goals.derivedProteinGoal)
        #expect(goals.effectiveCarbsGoal   == goals.derivedCarbsGoal)
        #expect(goals.effectiveFatGoal     == goals.derivedFatGoal)
    }

    @Test func effectiveGoalsUseManualWhenEnabled() {
        var goals = UserGoals(dailyCalorieGoal: 2000)
        goals.useManualMacros = true
        goals.proteinGoal = 180
        goals.carbsGoal   = 200
        goals.fatGoal     = 60
        #expect(goals.effectiveProteinGoal == 180)
        #expect(goals.effectiveCarbsGoal   == 200)
        #expect(goals.effectiveFatGoal     == 60)
    }

    @Test func effectiveGoalsFallBackToDerivedWhenManualIsZero() {
        // useManualMacros = true but all manual values are 0 → derived wins
        var goals = UserGoals(dailyCalorieGoal: 2000)
        goals.useManualMacros = true
        goals.proteinGoal = 0
        goals.carbsGoal   = 0
        goals.fatGoal     = 0
        #expect(goals.effectiveProteinGoal == goals.derivedProteinGoal)
        #expect(goals.effectiveCarbsGoal   == goals.derivedCarbsGoal)
        #expect(goals.effectiveFatGoal     == goals.derivedFatGoal)
    }

    @Test func effectiveGoalsFallBackPerMacroIndependently() {
        // Only protein is zero → only protein falls back; carbs and fat use manual
        var goals = UserGoals(dailyCalorieGoal: 2000)
        goals.useManualMacros = true
        goals.proteinGoal = 0
        goals.carbsGoal   = 250
        goals.fatGoal     = 70
        #expect(goals.effectiveProteinGoal == goals.derivedProteinGoal)
        #expect(goals.effectiveCarbsGoal   == 250)
        #expect(goals.effectiveFatGoal     == 70)
    }
}

// MARK: - Shared-State Tests
//
// LocalLogStore.shared, ProgressAnalyticsService, and AppState all read/write
// the same singleton. Wrapping them in one .serialized parent suite guarantees
// every test across all three nested suites runs one-at-a-time, preventing the
// clearAllLogs() / seed-data races that occur when sibling suites run in parallel.

@Suite(.serialized)
struct SharedStateTests {

// MARK: LocalLogStore
//
// Uses the real singleton (private init; no injection point).
// defer { clearAllLogs() } ensures cleanup even when a test fails.

struct LocalLogStoreTests {

    private let store = LocalLogStore.shared
    // A future key that won't match today and won't be pruned by the 30-day window.
    private let testKey = "2099-12-31"

    @Test func saveAndLoadRoundTrip() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        let item = FoodItem(name: "Apple", calories: 95, protein: 0.5, carbs: 25, fats: 0.3)
        store.save(items: [item], for: testKey)
        let loaded = store.loadItems(for: testKey)
        #expect(loaded.count           == 1)
        #expect(loaded.first?.name     == "Apple")
        #expect(loaded.first?.calories == 95)
    }

    @Test func savingEmptyArrayRemovesKey() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [FoodItem(name: "X", calories: 100)], for: testKey)
        store.save(items: [], for: testKey)
        #expect(store.loadItems(for: testKey).isEmpty)
    }

    @Test func loadMissingKeyReturnsEmpty() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        #expect(store.loadItems(for: "1970-01-01").isEmpty)
    }

    @Test func staleKeyIsPrunedImmediatelyOnSave() {
        // pruneOldLogs() is called inside save() — entries older than 30 days
        // are filtered out before the call returns.
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [FoodItem(name: "Old", calories: 50)], for: "2000-01-01")
        #expect(store.loadItems(for: "2000-01-01").isEmpty)
    }

    @Test func recentKeyIsNotPruned() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [FoodItem(name: "Fresh", calories: 400)], for: store.todayKey)
        #expect(store.loadItems(for: store.todayKey).count == 1)
    }

    @Test func deleteByIdRemovesOnlyTargetItem() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        let keep   = FoodItem(name: "Keep",   calories: 100)
        let remove = FoodItem(name: "Remove", calories: 200)
        store.save(items: [keep, remove], for: testKey)
        store.deleteItem(id: remove.id, from: testKey)
        let loaded = store.loadItems(for: testKey)
        #expect(loaded.count     == 1)
        #expect(loaded.first?.id == keep.id)
    }

    @Test func clearAllLogsEmptiesEntireStore() {
        store.save(items: [FoodItem(name: "Y", calories: 100)], for: testKey)
        store.clearAllLogs()
        #expect(store.loadItems(for: testKey).isEmpty)
        #expect(store.allLogs().isEmpty)
    }

    @Test func allLogsReturnsSortedNewestFirst() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        let keys = ["2099-01-01", "2099-12-31", "2099-06-15"]
        let item = FoodItem(name: "Z", calories: 10)
        keys.forEach { store.save(items: [item], for: $0) }
        let resultKeys = store.allLogs().map(\.dateString)
        #expect(resultKeys == resultKeys.sorted().reversed())
    }
}

// MARK: ProgressAnalyticsService
//
// Seeds LocalLogStore with keys relative to today so WeeklyLogService
// and ProgressAnalyticsService see the same date window.

struct ProgressAnalyticsTests {

    private let store = LocalLogStore.shared
    private let cal   = Calendar.current
    // 500 kcal, macros all zero — DaySummary.isEmpty checks totalCalories == 0,
    // so this item makes a day non-empty.
    private let meal = FoodItem(name: "Meal", calories: 500)

    private func key(daysAgo: Int) -> String {
        let date = cal.date(byAdding: .day, value: -daysAgo, to: Date())!
        return store.dateKey(for: date)
    }

    @Test func emptyStoreYieldsZeroAnalytics() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.days.count         == 7)
        #expect(r.daysWithData       == 0)
        #expect(r.consistencyPercent == 0)
        #expect(r.currentStreak      == 0)
        #expect(r.avgDailyCalories   == 0)
    }

    @Test func allSevenDaysLoggedGivesFullConsistency() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        for i in 0..<7 { store.save(items: [meal], for: key(daysAgo: i)) }
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.daysWithData       == 7)
        #expect(r.consistencyPercent == 100)
    }

    @Test func partialWeekConsistencyIsCorrect() {
        // 3 of 7 days → round(3/7 × 100) = round(42.857) = 43
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [meal], for: key(daysAgo: 0))
        store.save(items: [meal], for: key(daysAgo: 2))
        store.save(items: [meal], for: key(daysAgo: 5))
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.daysWithData       == 3)
        #expect(r.consistencyPercent == 43)
    }

    @Test func streakCountsConsecutiveDaysFromToday() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [meal], for: key(daysAgo: 0))
        store.save(items: [meal], for: key(daysAgo: 1))
        // gap at daysAgo 2+
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.currentStreak == 2)
    }

    @Test func streakBreaksOnGapDay() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [meal], for: key(daysAgo: 0))
        // gap at daysAgo: 1
        store.save(items: [meal], for: key(daysAgo: 2))
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.currentStreak == 1)
    }

    @Test func noLogTodayMeansStreakIsZero() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [meal], for: key(daysAgo: 1))
        store.save(items: [meal], for: key(daysAgo: 2))
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.currentStreak == 0)
    }

    @Test func avgCaloriesExcludesEmptyDays() {
        // Active: 500 + 300 = 800 over 2 days → avg = 400
        // Days 2–6 are empty and must not drag the average down
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        store.save(items: [FoodItem(name: "A", calories: 500)], for: key(daysAgo: 0))
        store.save(items: [FoodItem(name: "B", calories: 300)], for: key(daysAgo: 1))
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 7)
        #expect(r.avgDailyCalories == 400)
    }

    @Test func count30ReturnsThirtyDaySummaries() {
        store.clearAllLogs()
        defer { store.clearAllLogs() }
        let r = ProgressAnalyticsService.compute(goal: 2000, count: 30)
        #expect(r.days.count == 30)
    }
}

// MARK: AppState
//
// AppState is @MainActor; the struct inherits that isolation.
// Combine $log and $selectedDate sinks fire synchronously (willSet),
// so no awaiting is needed after mutations.

@MainActor
struct AppStateTests {

    @Test func initLoadsPersistedGoals() async {
        UserSettingsStore.shared.dailyCalorieGoal = 1800
        UserSettingsStore.shared.useManualMacros  = true
        UserSettingsStore.shared.proteinGoal      = 120
        defer { UserSettingsStore.shared.clearAll() }
        let state = AppState()
        #expect(state.goals.dailyCalorieGoal     == 1800)
        #expect(state.goals.useManualMacros      == true)
        #expect(state.goals.effectiveProteinGoal == 120)
    }

    @Test func initLoadsTodaysItems() async {
        LocalLogStore.shared.clearAllLogs()
        defer { LocalLogStore.shared.clearAllLogs() }
        LocalLogStore.shared.save(
            items: [FoodItem(name: "Breakfast", calories: 400)],
            for: LocalLogStore.shared.todayKey
        )
        let state = AppState()
        #expect(state.log.items.count       == 1)
        #expect(state.log.items.first?.name == "Breakfast")
    }

    @Test func dateSwitchLoadsCorrectItems() async {
        LocalLogStore.shared.clearAllLogs()
        defer { LocalLogStore.shared.clearAllLogs() }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let yKey = LocalLogStore.shared.dateKey(for: yesterday)
        LocalLogStore.shared.save(
            items: [FoodItem(name: "Yesterday", calories: 600)],
            for: yKey
        )
        let state = AppState()
        state.selectedDate = Calendar.current.startOfDay(for: yesterday)
        #expect(state.log.items.first?.name == "Yesterday")
    }

    @Test func logMutationPersistsToStoreForCurrentDate() async {
        LocalLogStore.shared.clearAllLogs()
        defer { LocalLogStore.shared.clearAllLogs() }
        let state = AppState()
        state.log.items.append(FoodItem(name: "Lunch", calories: 700))
        // $log sink fires synchronously via Combine willSet
        let saved = LocalLogStore.shared.loadItems(for: LocalLogStore.shared.todayKey)
        #expect(saved.count       == 1)
        #expect(saved.first?.name == "Lunch")
    }

    @Test func dateSwitchDoesNotCorruptCurrentDayItems() async {
        // Regression for the isSwitchingDate guard: switching selected date must
        // load the new day without writing it back under today's key.
        LocalLogStore.shared.clearAllLogs()
        defer { LocalLogStore.shared.clearAllLogs() }
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date())!
        let todayKey  = LocalLogStore.shared.todayKey
        let yKey      = LocalLogStore.shared.dateKey(for: yesterday)
        LocalLogStore.shared.save(items: [FoodItem(name: "Today",     calories: 500)], for: todayKey)
        LocalLogStore.shared.save(items: [FoodItem(name: "Yesterday", calories: 200)], for: yKey)
        let state = AppState()
        state.selectedDate = Calendar.current.startOfDay(for: yesterday)
        #expect(state.log.items.first?.name == "Yesterday")
        // today's persisted entry must be untouched
        let todayItems = LocalLogStore.shared.loadItems(for: todayKey)
        #expect(todayItems.count       == 1)
        #expect(todayItems.first?.name == "Today")
    }
}

} // SharedStateTests
