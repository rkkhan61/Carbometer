import SwiftUI

// MARK: - TabNavigator
//
// Owns the navigation path for tabs that have deep push navigation.
// • Library  → NavigationPath: smooth animated pop-to-root via path reset
// • Settings → Int reset ID:   one-level-deep, no @StateObject, .id() reset is safe
// • Home / Progress have no push navigation so no path is needed.

final class TabNavigator: ObservableObject {
    @Published var libraryPath   = NavigationPath()
    @Published var settingsReset = 0

    func popToRoot(tab: Int) {
        switch tab {
        case 4: libraryPath   = NavigationPath()
        case 3: settingsReset += 1
        default: break
        }
    }
}
