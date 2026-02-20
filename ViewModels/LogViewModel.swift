
import Foundation

@MainActor
final class LogViewModel: ObservableObject {
    @Published var appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func addFood(name: String, calories: Int) {
        let item = FoodItem(name: name, calories: calories)
        appState.log.items.insert(item, at: 0)
    }

    func delete(at offsets: IndexSet) {
        appState.log.items.remove(atOffsets: offsets)
    }
}
