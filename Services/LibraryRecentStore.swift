import Foundation

final class LibraryRecentStore: ObservableObject {
    static let shared = LibraryRecentStore()

    @Published private(set) var recentIDs: [String]
    private let key = "library.recentIDs.v1"
    private let maxCount = 20

    private init() {
        recentIDs = UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    func record(_ id: String) {
        var ids = recentIDs.filter { $0 != id }
        ids.insert(id, at: 0)
        if ids.count > maxCount { ids = Array(ids.prefix(maxCount)) }
        recentIDs = ids
        UserDefaults.standard.set(ids, forKey: key)
    }

    func clear() {
        recentIDs = []
        UserDefaults.standard.removeObject(forKey: key)
    }
}
