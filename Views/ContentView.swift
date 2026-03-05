import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()

    // First-launch gate (local-only)
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome: Bool = false

    var body: some View {
        Group {
            if hasSeenWelcome {
                mainTabs
            } else {
                WelcomeView {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        hasSeenWelcome = true
                    }
                }
            }
        }
        .environmentObject(appState)
        .tint(.blue) // clean tech accent
    }

    private var mainTabs: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "chart.pie.fill") }

            LogView()
                .tabItem { Label("Log", systemImage: "list.bullet") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
    }
}

#Preview {
    ContentView()
}
