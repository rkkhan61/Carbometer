import Foundation

// MARK: - LocalWeightStore
//
// Persists weight entries as JSON in Application Support.
// Height and target weight are stored in UserDefaults (small scalar values).

final class LocalWeightStore {

    static let shared = LocalWeightStore()

    // MARK: - UserDefaults keys
    private enum Key {
        static let heightCm      = "carbometer.heightCm"
        static let targetWeightKg = "carbometer.targetWeightKg"
        static let heightWasSet  = "carbometer.heightWasSet"
    }

    // MARK: - Storage
    private let fileURL: URL
    private var entries: [WeightEntry] = []

    // MARK: - Init
    private init() {
        let appSupport = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = appSupport.appendingPathComponent("Carbometer", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("weight_log.json")
        loadFromDisk()
    }

    // MARK: - Height (UserDefaults)

    /// Returns stored height in cm, defaulting to 170 if never set.
    var heightCm: Double {
        get {
            guard UserDefaults.standard.bool(forKey: Key.heightWasSet) else { return 170 }
            return UserDefaults.standard.double(forKey: Key.heightCm)
        }
        set {
            UserDefaults.standard.set(newValue, forKey: Key.heightCm)
            UserDefaults.standard.set(true, forKey: Key.heightWasSet)
        }
    }

    /// True once the user has explicitly saved a height value.
    var heightWasSet: Bool {
        UserDefaults.standard.bool(forKey: Key.heightWasSet)
    }

    // MARK: - Target weight (UserDefaults)

    var targetWeightKg: Double? {
        get {
            let v = UserDefaults.standard.double(forKey: Key.targetWeightKg)
            return v > 0 ? v : nil
        }
        set {
            if let v = newValue, v > 0 {
                UserDefaults.standard.set(v, forKey: Key.targetWeightKg)
            } else {
                UserDefaults.standard.removeObject(forKey: Key.targetWeightKg)
            }
        }
    }

    // MARK: - Weight entries

    /// Today's entry if the user has already logged weight today.
    func todayEntry() -> WeightEntry? {
        entries.last { Calendar.current.isDateInToday($0.date) }
    }

    /// Most recent entry regardless of date.
    func latestEntry() -> WeightEntry? {
        entries.last
    }

    /// Up to 7 most recent calendar days that have an entry, oldest → newest.
    /// Days with no entry are omitted (callers decide how to display gaps).
    func last7() -> [WeightEntry] {
        let cal = Calendar.current
        // One representative (latest) entry per calendar day, last 30 days window
        var byDay: [String: WeightEntry] = [:]
        for entry in entries {
            let key = dayKey(for: entry.date)
            byDay[key] = entry          // later entries overwrite earlier ones
        }
        let sorted = byDay.values.sorted { $0.date < $1.date }
        return Array(sorted.suffix(7))
    }

    /// All stored weight entries, oldest → newest.
    func allEntries() -> [WeightEntry] { entries }

    /// Save (or update) today's weight. Returns false if the disk write failed.
    @discardableResult
    func save(kilograms: Double) -> Bool {
        let cal = Calendar.current
        if let idx = entries.indices.last(where: { cal.isDateInToday(entries[$0].date) }) {
            entries[idx] = WeightEntry(date: Date(), kilograms: kilograms)
        } else {
            entries.append(WeightEntry(date: Date(), kilograms: kilograms))
        }
        return saveToDisk()
    }

    // MARK: - Clear All

    /// Wipes all weight entries and height/target-weight preferences.
    /// Call as part of a full app reset.
    func clearAll() {
        entries = []
        try? FileManager.default.removeItem(at: fileURL)
        [Key.heightCm, Key.targetWeightKg, Key.heightWasSet].forEach {
            UserDefaults.standard.removeObject(forKey: $0)
        }
    }

    // MARK: - Private helpers

    private func dayKey(for date: Date) -> String {
        DateFormatters.yyyyMMdd.string(from: date)
    }

    private func loadFromDisk() {
        guard
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? JSONDecoder().decode([WeightEntry].self, from: data)
        else { return }
        entries = decoded.sorted { $0.date < $1.date }
    }

    @discardableResult
    private func saveToDisk() -> Bool {
        // Keep last 365 entries max
        if entries.count > 365 { entries = Array(entries.suffix(365)) }
        guard let data = try? JSONEncoder().encode(entries) else { return false }
        do {
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
