import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {
    @Published var goals = UserGoals()
    @Published var log = DailyLog()
    @Published var selectedFoodImageData: Data? = nil

    private var cancellables = Set<AnyCancellable>()

    init() {
        // ── 1. Restore today's items from disk ──────────────────────────────
        let stored = LocalLogStore.shared.loadItems(for: LocalLogStore.shared.todayKey)
        if !stored.isEmpty {
            log = DailyLog(items: stored)
        }

        // ── 2. Autosave: any mutation to `log` (add, delete, reorder)
        //       automatically persists to disk without touching ViewModels or views.
        //       .dropFirst() skips the initial current-value replay on subscription.
        $log
            .dropFirst()
            .sink { newLog in
                LocalLogStore.shared.save(
                    items: newLog.items,
                    for: LocalLogStore.shared.todayKey
                )
            }
            .store(in: &cancellables)
    }
}
