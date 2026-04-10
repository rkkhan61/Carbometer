import Foundation

// MARK: - Shared date formatters
//
// Cached static instances — DateFormatter is expensive to create and
// thread-unsafe when mutated, so we allocate once and reuse.

enum DateFormatters {
    /// yyyy-MM-dd key used by all persistence stores and DailyLog identity.
    static let yyyyMMdd: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = .current
        return f
    }()
}
