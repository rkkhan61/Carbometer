import SwiftUI

struct ContentView: View {
    @StateObject private var appState = AppState()
    @StateObject private var vm = LogViewModel(appState: AppState())

    @State private var showingWelcome = true
    @State private var selectedTab = 0
    @State private var showAddOptions = false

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
        .onAppear {
            // Wire the shared VM to the real AppState once the view appears
            vm.appState = appState
        }
    }

    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                DashboardView()
            }
            .tabItem { Label("Home", systemImage: "house.fill") }
            .tag(0)

            // This tab never shows a screen — tapping it triggers the add sheet
            Color.clear
                .tabItem { Label("Add", systemImage: "plus.circle.fill") }
                .tag(1)

            NavigationStack {
                ProgressScreenView()
            }
            .tabItem { Label("Progress", systemImage: "chart.bar.fill") }
            .tag(2)

            NavigationStack {
                SettingsView()
            }
            .tabItem { Label("Settings", systemImage: "gearshape.fill") }
            .tag(3)
        }
        .onChange(of: selectedTab) { _, newTab in
            if newTab == 1 {
                showAddOptions = true
                selectedTab = 0   // snap back so no blank screen ever shows
            }
        }
        .sheet(isPresented: $showAddOptions) {
            AddLogOptionsSheet(vm: vm)
                .environmentObject(appState)
        }
    }
}

#Preview {
    ContentView()
}
