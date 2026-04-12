import Foundation

struct UserGoals {
    var dailyCalorieGoal: Int = 2000
    var useManualMacros: Bool = false
    var proteinGoal: Int = 0   // grams; 0 = use auto-derived
    var carbsGoal: Int = 0
    var fatGoal: Int = 0

    // MARK: - Derived (from calorie goal, standard macro split)

    var derivedProteinGoal: Int { max(Int(Double(dailyCalorieGoal) * 0.30 / 4), 1) }
    var derivedCarbsGoal:   Int { max(Int(Double(dailyCalorieGoal) * 0.45 / 4), 1) }
    var derivedFatGoal:     Int { max(Int(Double(dailyCalorieGoal) * 0.25 / 9), 1) }

    // MARK: - Effective (manual when set, derived otherwise)

    var effectiveProteinGoal: Int { useManualMacros && proteinGoal > 0 ? proteinGoal : derivedProteinGoal }
    var effectiveCarbsGoal:   Int { useManualMacros && carbsGoal   > 0 ? carbsGoal   : derivedCarbsGoal }
    var effectiveFatGoal:     Int { useManualMacros && fatGoal     > 0 ? fatGoal     : derivedFatGoal }
}
