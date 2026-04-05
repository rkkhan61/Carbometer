import Foundation
final class LocalLogStore {

    // MARK: - Singleton

    static let shared = LocalLogStore()

    // MARK: - Retention config
    // ─────────────────────────────────────────────────────────────────────────
    // Change this one constant to adjust how many days of history are kept.
    // 7  → one week   (current)
    // 30 → one month  (future calendar / charts feature)
    // ─────────────────────────────────────────────────────────────────────────
    static let maxStoredDays: Int = 7

    // MARK: - Storage

    private let fileURL: URL
    private var store: [String: [FoodItem]] = [:]

    // MARK: - Init

    private init() {
        let appSupport = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = appSupport.appendingPathComponent("Carbometer", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("daily_logs.json")
        loadFromDisk()
    }

    // MARK: - Public API

    // The date key for today (yyyy-MM-dd).
    var todayKey: String { dateKey(for: Date()) }

    // Returns all stored items for the given date key, or an empty array.
    func loadItems(for dateKey: String) -> [FoodItem] {
        store[dateKey] ?? []
    }

    // Replaces the full items list for a date key and writes to disk.
    // Called automatically by AppState's autosave whenever `log` changes.
    func save(items: [FoodItem], for dateKey: String) {
        // Don't store empty-day entries — keeps the JSON file clean
        if items.isEmpty {
            store.removeValue(forKey: dateKey)
        } else {
            store[dateKey] = items
        }
        pruneOldLogs()
        saveToDisk()
    }

    // Removes a single item by ID from a specific date. Useful for targeted
    // deletions without replacing the full array.
    func deleteItem(id: UUID, from dateKey: String) {
        store[dateKey]?.removeAll { $0.id == id }
        saveToDisk()
    }

    // All stored logs sorted newest-first.
    // Ready for the mini calendar, 7-day chart, and history screens.
    func allLogs() -> [(dateString: String, items: [FoodItem])] {
        store
            .map { (dateString: $0.key, items: $0.value) }
            .sorted { $0.dateString > $1.dateString }
    }

    // Deletes every stored entry and writes an empty store to disk.
    // Use for "Start Fresh" / reset / testing.
    func clearAllLogs() {
        store = [:]
        saveToDisk()
    }

    // Converts a `Date` to a consistent yyyy-MM-dd key string.
    func dateKey(for date: Date) -> String {
        Self.dateFormatter.string(from: date)
    }

    // MARK: - Pruning

    // Removes entries older than `maxStoredDays` days.
    // ISO date strings compare lexicographically == chronologically, so
    // a plain >= string comparison is safe and cheap.
    private func pruneOldLogs() {
        guard let cutoffDate = Calendar.current.date(
            byAdding: .day,
            value: -(Self.maxStoredDays - 1),
            to: Date()
        ) else { return }
        let cutoffKey = dateKey(for: cutoffDate)
        store = store.filter { $0.key >= cutoffKey }
    }

    // MARK: - Disk I/O

    private func loadFromDisk() {
        guard
            let data = try? Data(contentsOf: fileURL),
            let decoded = try? JSONDecoder().decode([String: [FoodItem]].self, from: data)
        else { return }
        store = decoded
        pruneOldLogs()  // clean up stale entries in case the app was idle for days
    }

    private func saveToDisk() {
        guard let data = try? JSONEncoder().encode(store) else { return }
        try? data.write(to: fileURL, options: .atomic)  // atomic write prevents corruption
    }

    // MARK: - Date formatter (cached — DateFormatter is expensive to create)

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")  // prevents locale-dependent parsing bugs
        f.timeZone = .current
        return f
    }()
}
