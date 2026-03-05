import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()

    @State private var showingWelcome: Bool = true

    var body: some View {
        Group {
            if showingWelcome {
                WelcomeView {
                    withAnimation(.easeInOut(duration: 0.35)) {
                        showingWelcome = false
                    }
                }
            } else {
                mainTabs
            }
        }
        .environmentObject(appState)
        .tint(.blue)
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
