import SwiftUI

// MARK: - Shared App Colors
//
// Single source of truth for colours used across multiple screens.
// Update here; every consumer updates automatically.

extension Color {

    // MARK: Page background
    //
    // Deep charcoal in dark mode (not pitch black — layered feel).
    // UIKit systemGroupedBackground in light mode.
    static func appGroupedBackground(_ colorScheme: ColorScheme) -> Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: UIColor.systemGroupedBackground)
    }

    // MARK: Canonical macro colours
    static let macroProtein = Color(red: 0.88, green: 0.27, blue: 0.27)
    static let macroCarbs   = Color(red: 0.94, green: 0.55, blue: 0.15)
    static let macroFats    = Color(red: 0.25, green: 0.52, blue: 0.90)
}
