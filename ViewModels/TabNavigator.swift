import SwiftUI

// MARK: - TabNavigator
//
// One NavigationPath per navigable tab.
// Resetting a path pops smoothly back to root (same animation as normal back navigation).
// Tags: 0 = Home, 2 = Progress, 3 = Settings, 4 = Library

final class TabNavigator: ObservableObject {
    @Published var homePath     = NavigationPath()
    @Published var progressPath = NavigationPath()
    @Published var settingsPath = NavigationPath()
    @Published var libraryPath  = NavigationPath()

    func popToRoot(tab: Int) {
        switch tab {
        case 0: homePath     = NavigationPath()
        case 2: progressPath = NavigationPath()
        case 3: settingsPath = NavigationPath()
        case 4: libraryPath  = NavigationPath()
        default: break
        }
    }
}
