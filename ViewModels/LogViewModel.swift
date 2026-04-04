import Foundation

@MainActor
final class LogViewModel: ObservableObject {
    @Published var appState: AppState

    init(appState: AppState) {
        self.appState = appState
    }

    func addFood(
        name: String,
        calories: Int,
        protein: Double = 0,
        carbs: Double = 0,
        fats: Double = 0
    ) {
        let item = FoodItem(
            name: name,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fats: fats
        )

        appState.log.items.insert(item, at: 0)
    }

    func delete(at offsets: IndexSet) {
        appState.log.items.remove(atOffsets: offsets)
    }
}
