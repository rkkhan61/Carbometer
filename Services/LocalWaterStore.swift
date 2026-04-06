import Foundation

// MARK: - LocalWaterStore
//
// Persists daily water glass counts in UserDefaults, keyed by date.
// Each date gets a single integer value (glasses logged that day).
// Intentionally lightweight — water is a scalar per day, not a time-series.

final class LocalWaterStore {

    static let shared = LocalWaterStore()
    private init() {}

    private static let keyPrefix = "carbometer.water."

    // MARK: - Read / Write

    func glasses(for date: Date) -> Int {
        UserDefaults.standard.integer(forKey: dayKey(for: date))
    }

    func setGlasses(_ count: Int, for date: Date) {
        UserDefaults.standard.set(count, forKey: dayKey(for: date))
    }

    // MARK: - Clear All

    /// Removes all date-keyed water entries from UserDefaults.
    func clearAll() {
        let ud = UserDefaults.standard
        ud.dictionaryRepresentation().keys
            .filter { $0.hasPrefix(Self.keyPrefix) }
            .forEach { ud.removeObject(forKey: $0) }
    }

    // MARK: - Private

    private func dayKey(for date: Date) -> String {
        Self.keyPrefix + Self.dateFormatter.string(from: date)
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f
    }()
}
