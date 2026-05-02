import Foundation

final class ExportService {

    static let shared = ExportService()
    private init() {}

    // MARK: - Public API

    /// Builds JSON + two CSV files in a timestamped temp folder and returns their URLs.
    func exportAll() throws -> [URL] {
        let tag = Int(Date().timeIntervalSince1970)
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("CarbometerExport_\(tag)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)

        let jsonURL     = tmp.appendingPathComponent("carbometer_export.json")
        let foodCSVURL  = tmp.appendingPathComponent("food_log.csv")
        let weightCSVURL = tmp.appendingPathComponent("weight_log.csv")

        try buildJSON().write(to: jsonURL)
        try buildFoodCSV().write(to: foodCSVURL, atomically: true, encoding: .utf8)
        try buildWeightCSV().write(to: weightCSVURL, atomically: true, encoding: .utf8)

        return [jsonURL, foodCSVURL, weightCSVURL]
    }

    // MARK: - JSON

    private struct ExportPayload: Encodable {
        let exportedAt: String
        let appVersion: String
        let logs: [DayLog]
        let goals: GoalsSnapshot
        let weightEntries: [WeightSnapshot]
        let waterEntries: [WaterSnapshot]

        struct DayLog: Encodable {
            let date: String
            let items: [FoodItem]
        }
        struct GoalsSnapshot: Encodable {
            let dailyCalorieGoal: Int
            let useManualMacros: Bool
            let proteinGoal: Int
            let carbsGoal: Int
            let fatGoal: Int
        }
        struct WeightSnapshot: Encodable {
            let date: String
            let kilograms: Double
        }
        struct WaterSnapshot: Encodable {
            let date: String
            let glasses: Int
        }
    }

    private func buildJSON() throws -> Data {
        let s = UserSettingsStore.shared

        let logs = LocalLogStore.shared.allLogs().map {
            ExportPayload.DayLog(date: $0.dateString, items: $0.items)
        }
        let goals = ExportPayload.GoalsSnapshot(
            dailyCalorieGoal: s.dailyCalorieGoal,
            useManualMacros: s.useManualMacros,
            proteinGoal: s.proteinGoal,
            carbsGoal: s.carbsGoal,
            fatGoal: s.fatGoal
        )
        let weights = LocalWeightStore.shared.allEntries().map {
            ExportPayload.WeightSnapshot(date: iso8601.string(from: $0.date), kilograms: $0.kilograms)
        }
        let water = allWaterSnapshots()
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"

        let payload = ExportPayload(
            exportedAt: iso8601.string(from: Date()),
            appVersion: version,
            logs: logs,
            goals: goals,
            weightEntries: weights,
            waterEntries: water
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(payload)
    }

    // MARK: - Food CSV

    private func buildFoodCSV() -> String {
        var rows = ["Date,Food Name,Calories,Protein (g),Carbs (g),Fat (g)"]
        for day in LocalLogStore.shared.allLogs() {
            for item in day.items {
                rows.append([
                    csvEscape(day.dateString),
                    csvEscape(item.name),
                    "\(item.calories)",
                    String(format: "%.1f", item.protein),
                    String(format: "%.1f", item.carbs),
                    String(format: "%.1f", item.fats)
                ].joined(separator: ","))
            }
        }
        return rows.joined(separator: "\n")
    }

    // MARK: - Weight CSV

    private func buildWeightCSV() -> String {
        var rows = ["Date,Weight (kg)"]
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        for entry in LocalWeightStore.shared.allEntries() {
            rows.append([
                csvEscape(fmt.string(from: entry.date)),
                String(format: "%.2f", entry.kilograms)
            ].joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    // MARK: - Water

    private func allWaterSnapshots() -> [ExportPayload.WaterSnapshot] {
        let prefix = "carbometer.water."
        return UserDefaults.standard.dictionaryRepresentation()
            .filter { $0.key.hasPrefix(prefix) }
            .compactMap { key, value -> ExportPayload.WaterSnapshot? in
                guard let count = value as? Int, count > 0 else { return nil }
                let dateString = String(key.dropFirst(prefix.count))
                return ExportPayload.WaterSnapshot(date: dateString, glasses: count)
            }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Helpers

    private let iso8601: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private func csvEscape(_ value: String) -> String {
        guard value.contains(",") || value.contains("\"") || value.contains("\n") else {
            return value
        }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
