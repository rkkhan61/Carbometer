
import Foundation

@MainActor
final class AppState: ObservableObject {
    @Published var goals = UserGoals()
    @Published var log = DailyLog()
}
