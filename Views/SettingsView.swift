import SwiftUI

enum SettingsRoute: Hashable {
    case goals
    case bodyMetrics
    case appearance
    case dataManagement
}

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            settingsHeader
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    heroCard
                    trackingSection
                    appSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 132) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .navigationDestination(for: SettingsRoute.self) { route in
            switch route {
            case .goals:
                GoalsSettingsView()
            case .bodyMetrics:
                ProfileSettingsView()
            case .appearance:
                AppearanceSettingsView()
            case .dataManagement:
                DataManagementView()
            }
        }
    }

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var settingsHeader: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.gray.opacity(colorScheme == .dark ? 0.22 : 0.11))
                    .frame(width: 38, height: 38)
                Text("⚙️")
                    .font(.system(size: 20))
            }

            Text("Settings")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()
        }
    }

    private var heroCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(
                    LinearGradient(
                        colors: [Color.blue.opacity(0.88), Color.blue.opacity(0.50)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Color.blue.opacity(0.30), radius: 14, y: 6)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Daily Calorie Goal")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.80))

                    Text("\(appState.goals.dailyCalorieGoal) kcal")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())

                    Text("Tap Nutrition Goals to update")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.65))
                }

                Spacer()

                Image(systemName: "flame.fill")
                    .font(.system(size: 50, weight: .ultraLight))
                    .foregroundStyle(Color.white.opacity(0.18))
            }
            .padding(20)
        }
    }

    private var trackingSection: some View {
        SettingsSectionGroup(title: "Goals & Tracking") {
            SettingsNavRow(
                emoji: "🎯",
                title: "Nutrition Goals",
                subtitle: "Daily calories & macro targets",
                route: .goals
            )

            Divider()
                .padding(.leading, 16 + 36 + 14)
                .opacity(0.38)

            SettingsNavRow(
                emoji: "⚖️",
                title: "Body Metrics",
                subtitle: "Height, weight, age & sex",
                route: .bodyMetrics
            )
        }
    }

    private var appSection: some View {
        SettingsSectionGroup(title: "App") {
            SettingsNavRow(
                emoji: "🪞",
                title: "Appearance",
                subtitle: "Light, dark, or system theme",
                route: .appearance
            )

            Divider()
                .padding(.leading, 16 + 36 + 14)
                .opacity(0.38)

            SettingsNavRow(
                emoji: "💾",
                title: "Data Management",
                subtitle: "Export, clear & manage logs",
                route: .dataManagement
            )
        }
    }
}

private struct SettingsSectionGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.colorScheme) private var cs

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .tracking(0.5)
                .padding(.horizontal, 4)

            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(cs == .dark ? Color(white: 0.14) : Color.white)
                    .shadow(
                        color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.06),
                        radius: cs == .dark ? 10 : 12,
                        y: cs == .dark ? 3 : 4
                    )

                VStack(spacing: 0) {
                    content()
                }
                .padding(.vertical, 4)
            }
        }
    }
}

private struct SettingsNavRow: View {
    let emoji: String
    let title: String
    let subtitle: String?
    let route: SettingsRoute

    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: 14) {
                Text(emoji)
                    .font(.system(size: 20))
                    .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.secondary.opacity(0.40))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environmentObject(AppState())
}
