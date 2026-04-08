import Foundation

final class LibraryFavoritesStore: ObservableObject {
    static let shared = LibraryFavoritesStore()

    @Published private(set) var favoriteIDs: Set<String>
    private let key = "library.favoriteIDs.v1"

    private init() {
        let saved = UserDefaults.standard.stringArray(forKey: key) ?? []
        favoriteIDs = Set(saved)
    }

    func toggle(_ id: String) {
        if favoriteIDs.contains(id) {
            favoriteIDs.remove(id)
        } else {
            favoriteIDs.insert(id)
        }
        UserDefaults.standard.set(Array(favoriteIDs), forKey: key)
    }

    func isFavorite(_ id: String) -> Bool { favoriteIDs.contains(id) }
}
