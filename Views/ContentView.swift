import SwiftUI

// MARK: - ContentView

struct ContentView: View {
    @StateObject private var appState: AppState
    @StateObject private var vm: LogViewModel
    @StateObject private var navigator = TabNavigator()

    init() {
        let sharedState = AppState()
        _appState = StateObject(wrappedValue: sharedState)
        _vm = StateObject(wrappedValue: LogViewModel(appState: sharedState))
    }

    @State private var showingWelcome  = true
    @State private var selectedTab     = 0
    @State private var showAddOptions  = false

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
        .environmentObject(navigator)
    }

    // MARK: - Tab shell

    private var mainTabs: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                // Home
                NavigationStack(path: $navigator.homePath) { DashboardView() }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(0)

                Color.clear
                    .toolbar(.hidden, for: .tabBar)
                    .tag(1)

                // Progress
                NavigationStack(path: $navigator.progressPath) { ProgressScreenView() }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(2)

                // Library — NavigationPath enables smooth animated pop-to-root
                NavigationStack(path: $navigator.libraryPath) { LibraryView(logVM: vm) }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(4)

                // Settings — NavigationPath for reliable pop-to-root (no .id() hack)
                NavigationStack(path: $navigator.settingsPath) { SettingsView() }
                    .toolbar(.hidden, for: .tabBar)
                    .tag(3)
            }
            .tint(.blue)
            .onChange(of: selectedTab) { _, newTab in
                if newTab == 1 {
                    showAddOptions = true
                    selectedTab = 0
                }
            }
            .sheet(isPresented: $showAddOptions) {
                AddLogOptionsSheet(vm: vm)
                    .environmentObject(appState)
            }

            FloatingTabBar(
                selectedTab: $selectedTab,
                onRetapActiveTab: { tab in navigator.popToRoot(tab: tab) },
                onAddTap: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    showAddOptions = true
                }
            )
            .padding(.horizontal, 20)
            .padding(.bottom, 20)

            // Persistence error banner — floats above tab bar, auto-dismisses
            if let error = appState.saveError {
                VStack {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.system(size: 14))
                        Text(error)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.primary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
                        withAnimation(.easeOut(duration: 0.25)) {
                            appState.saveError = nil
                        }
                    }
                }
            }
        }
        .animation(.easeInOut(duration: 0.3), value: appState.saveError)
    }
}

// MARK: - Tab Spec

private struct TabSpec: Identifiable {
    let id   = UUID()
    let tag: Int
    let icon: String
    let label: String
    var isEnabled: Bool = true
}

// MARK: - Floating Tab Bar

private struct FloatingTabBar: View {
    @Binding var selectedTab: Int
    let onRetapActiveTab: (Int) -> Void
    let onAddTap: () -> Void
    @Environment(\.colorScheme) private var cs

    private let leftTabs: [TabSpec] = [
        TabSpec(tag: 0, icon: "house.fill",      label: "Home"),
        TabSpec(tag: 2, icon: "chart.bar.fill",  label: "Progress"),
    ]
    private let rightTabs: [TabSpec] = [
        TabSpec(tag: 4, icon: "books.vertical.fill", label: "Library"),
        TabSpec(tag: 3, icon: "gearshape.fill",  label: "Settings"),
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(leftTabs)  { spec in navButton(spec: spec) }
            addButton.frame(maxWidth: .infinity)
            ForEach(rightTabs) { spec in navButton(spec: spec) }
        }
        .padding(.horizontal, 10)
        .frame(height: 72)
        .background(
            RoundedRectangle(cornerRadius: 36)
                .fill(cs == .dark ? Color(white: 0.13) : Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 36)
                        .strokeBorder(
                            cs == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05),
                            lineWidth: 1
                        )
                )
                .shadow(
                    color: cs == .dark ? .black.opacity(0.55) : .black.opacity(0.13),
                    radius: 26, y: 8
                )
        )
    }

    // MARK: Nav button

    @ViewBuilder
    private func navButton(spec: TabSpec) -> some View {
        let active = selectedTab == spec.tag
        Button {
            guard spec.isEnabled else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if active {
                // Re-tap: pop the tab to its root
                onRetapActiveTab(spec.tag)
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.72)) {
                    selectedTab = spec.tag
                }
            }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if active {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.blue.opacity(cs == .dark ? 0.22 : 0.10))
                            .frame(width: 48, height: 30)
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                    }
                    Image(systemName: spec.icon)
                        .font(.system(size: 17, weight: active ? .semibold : .regular))
                        .foregroundStyle(
                            active
                                ? Color.blue
                                : (spec.isEnabled ? Color.secondary.opacity(0.6) : Color.secondary.opacity(0.3))
                        )
                        .scaleEffect(active ? 1.08 : 1.0)
                        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: active)
                }
                .frame(width: 48, height: 30)

                Text(spec.label)
                    .font(.system(size: 9, weight: active ? .semibold : .medium))
                    .foregroundStyle(
                        active
                            ? Color.blue
                            : (spec.isEnabled ? Color.secondary.opacity(0.6) : Color.secondary.opacity(0.3))
                    )
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!spec.isEnabled)
        .animation(.spring(response: 0.28, dampingFraction: 0.72), value: active)
    }

    // MARK: Add button

    private var addButton: some View {
        Button(action: onAddTap) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.30, green: 0.56, blue: 0.98),
                                Color(red: 0.14, green: 0.36, blue: 0.88),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                    .shadow(
                        color: Color(red: 0.22, green: 0.45, blue: 0.92).opacity(0.45),
                        radius: 12, y: 4
                    )
                Image(systemName: "plus")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(ScaleButtonStyle(scale: 0.91))
    }
}

// MARK: - Scale Button Style (app-wide)

struct ScaleButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.94
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.70), value: configuration.isPressed)
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
