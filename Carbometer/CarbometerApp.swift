
import SwiftUI

@main
struct CarbometerApp: App {
    /// Mirrors UserSettingsStore's appearanceMode key so SwiftUI re-renders when it changes.
    @AppStorage("carbometer.appearance.mode") private var appearanceRaw: String = "system"

    private var preferredColorScheme: ColorScheme? {
        switch appearanceRaw {
        case "light": return .light
        case "dark":  return .dark
        default:      return nil   // nil = follow system
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(preferredColorScheme)
        }
    }
}
