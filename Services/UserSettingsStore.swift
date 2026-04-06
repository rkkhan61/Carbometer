import Foundation

// MARK: - UnitSystem

enum UnitSystem: String {
    case metric   = "metric"
    case imperial = "imperial"
}

// MARK: - AppearanceMode

enum AppearanceMode: String {
    case system = "system"
    case light  = "light"
    case dark   = "dark"
}

// MARK: - UserSettingsStore
//
// Lightweight UserDefaults-backed singleton for all scalar user preferences.
// Separate from LocalLogStore (food logs) and LocalWeightStore (weight time-series).
// Height lives in LocalWeightStore so the WellnessCarousel BMI card stays in sync.

final class UserSettingsStore {

    static let shared = UserSettingsStore()
    private init() {}

    private let ud = UserDefaults.standard

    private enum Key {
        static let dailyCalorieGoal = "carbometer.goals.calories"
        static let proteinGoal      = "carbometer.goals.protein"
        static let carbsGoal        = "carbometer.goals.carbs"
        static let fatGoal          = "carbometer.goals.fat"
        static let useManualMacros  = "carbometer.goals.manualMacros"
        static let age              = "carbometer.profile.age"
        static let sex              = "carbometer.profile.sex"
        static let unitSystem       = "carbometer.profile.unitSystem"
        static let appearanceMode   = "carbometer.appearance.mode"
    }

    // MARK: - Calorie Goal

    var dailyCalorieGoal: Int {
        get {
            let v = ud.integer(forKey: Key.dailyCalorieGoal)
            return v > 0 ? v : 2000
        }
        set { ud.set(newValue, forKey: Key.dailyCalorieGoal) }
    }

    // MARK: - Macro Goals

    var useManualMacros: Bool {
        get { ud.bool(forKey: Key.useManualMacros) }
        set { ud.set(newValue, forKey: Key.useManualMacros) }
    }

    /// Stored protein goal in grams. 0 = not set (use auto-derived).
    var proteinGoal: Int {
        get { ud.integer(forKey: Key.proteinGoal) }
        set { ud.set(max(0, newValue), forKey: Key.proteinGoal) }
    }

    var carbsGoal: Int {
        get { ud.integer(forKey: Key.carbsGoal) }
        set { ud.set(max(0, newValue), forKey: Key.carbsGoal) }
    }

    var fatGoal: Int {
        get { ud.integer(forKey: Key.fatGoal) }
        set { ud.set(max(0, newValue), forKey: Key.fatGoal) }
    }

    // MARK: - Profile

    var age: Int {
        get {
            let v = ud.integer(forKey: Key.age)
            return v > 0 ? v : 28
        }
        set { ud.set(newValue, forKey: Key.age) }
    }

    /// 0 = Male, 1 = Female
    var sex: Int {
        get { ud.integer(forKey: Key.sex) }
        set { ud.set(newValue, forKey: Key.sex) }
    }

    // MARK: - Unit System

    var unitSystem: UnitSystem {
        get { UnitSystem(rawValue: ud.string(forKey: Key.unitSystem) ?? "") ?? .metric }
        set { ud.set(newValue.rawValue, forKey: Key.unitSystem) }
    }

    // MARK: - Appearance

    var appearanceMode: AppearanceMode {
        get { AppearanceMode(rawValue: ud.string(forKey: Key.appearanceMode) ?? "") ?? .system }
        set { ud.set(newValue.rawValue, forKey: Key.appearanceMode) }
    }

    // MARK: - Clear All

    /// Removes all app settings from UserDefaults.
    /// Call alongside LocalLogStore.clearAllLogs() and LocalWeightStore.clearAll()
    /// for a complete factory reset.
    func clearAll() {
        [Key.dailyCalorieGoal, Key.proteinGoal, Key.carbsGoal, Key.fatGoal,
         Key.useManualMacros, Key.age, Key.sex, Key.unitSystem, Key.appearanceMode
        ].forEach { ud.removeObject(forKey: $0) }
    }
}
