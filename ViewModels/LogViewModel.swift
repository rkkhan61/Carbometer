
import Foundation

@MainActor
final class LogViewModel: ObservableObject {
    @Published var log = DailyLog()
    
    func addFood(name: String, calories: Int) {
        let item = FoodItem(name: name, calories: calories)
        log.items.insert(item, at: 0)
    }
    
    func delete(at offsets: IndexSet) {
        log.items.remove(atOffsets: offsets)
    }
}
