
import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var goals = UserGoals()
    @Published var log = DailyLog()
    
    @Published var selectedFoodImageData: Data? = nil
}
