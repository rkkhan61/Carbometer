import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var goals = UserGoals()
    @Published var log = DailyLog()
    @Published var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    /// Incremented on full data reset so child views can react without direct coupling.
    @Published var resetVersion: Int = 0
    /// Set when a food-log disk write fails; cleared automatically after display.
    @Published var saveError: String? = nil

    private var cancellables = Set<AnyCancellable>()

    /// Prevents the autosave sink from writing during a programmatic log load.
    ///
    /// Root-cause note: @Published fires its publisher in willSet, meaning
    /// self.selectedDate still holds the OLD date when $selectedDate.sink runs.
    /// Without this flag, self.log = DailyLog(items: newDayItems) triggers
    /// $log.sink, which reads the stale self.selectedDate and writes the new
    /// day's items under the old day's key — silently corrupting both days.
    private var isSwitchingDate = false

    init() {
        // ── 0. Restore persisted goals ───────────────────────────────────────
        let store = UserSettingsStore.shared
        goals.dailyCalorieGoal = store.dailyCalorieGoal
        goals.useManualMacros  = store.useManualMacros
        goals.proteinGoal      = store.proteinGoal
        goals.carbsGoal        = store.carbsGoal
        goals.fatGoal          = store.fatGoal

        // ── 1. Load today's items from disk on launch ────────────────────────
        let stored = LocalLogStore.shared.loadItems(for: LocalLogStore.shared.todayKey)
        if !stored.isEmpty {
            log = DailyLog(items: stored)
        }

        // ── 2. Autosave ──────────────────────────────────────────────────────
        // Fires only on genuine user edits (add / delete food).
        // Skipped during date-switch loads via the isSwitchingDate guard.
        // Uses newDate (the publisher value) NOT self.selectedDate, because
        // @Published has not stored the new value yet when the sink fires.
        $log
            .dropFirst()
            .sink { [weak self] newLog in
                guard let self, !self.isSwitchingDate else { return }
                // At this point we are NOT inside a date-switch load,
                // so self.selectedDate is the fully-stored current date.
                let key = LocalLogStore.shared.dateKey(for: self.selectedDate)
                let ok = LocalLogStore.shared.save(items: newLog.items, for: key)
                if !ok {
                    self.saveError = "Could not save your food log. Check available storage."
                }
            }
            .store(in: &cancellables)

        // ── 3. Persist goals ─────────────────────────────────────────────────
        $goals
            .dropFirst()
            .sink { newGoals in
                let s = UserSettingsStore.shared
                s.dailyCalorieGoal = newGoals.dailyCalorieGoal
                s.useManualMacros  = newGoals.useManualMacros
                s.proteinGoal      = newGoals.proteinGoal
                s.carbsGoal        = newGoals.carbsGoal
                s.fatGoal          = newGoals.fatGoal
            }
            .store(in: &cancellables)

        // ── 4. Date switching ────────────────────────────────────────────────
        // Uses the newDate parameter directly — never self.selectedDate —
        // because self.selectedDate is stale (willSet has not stored it yet).
        $selectedDate
            .dropFirst()
            .removeDuplicates()
            .sink { [weak self] newDate in
                guard let self else { return }
                self.isSwitchingDate = true          // block autosave
                let key = LocalLogStore.shared.dateKey(for: newDate)
                let items = LocalLogStore.shared.loadItems(for: key)
                self.log = DailyLog(items: items)   // safe: autosave skipped
                self.isSwitchingDate = false         // re-enable autosave
            }
            .store(in: &cancellables)
    }
}
