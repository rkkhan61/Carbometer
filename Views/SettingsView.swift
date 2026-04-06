import SwiftUI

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
                    goalsSection
                    dataSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 36)
            }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: - Background

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    // MARK: - Header

    private var settingsHeader: some View {
        HStack(spacing: 10) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.tertiary)

            Text("Settings")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()
        }
    }

    // MARK: - Hero Card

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

    // MARK: - Section: Goals & Tracking

    private var goalsSection: some View {
        SettingsSectionGroup(title: "Goals & Tracking") {
            SettingsNavRow(
                icon: "target",
                iconColor: .orange,
                title: "Nutrition Goals",
                subtitle: "Daily calories & macro targets",
                destination: GoalsSettingsView()
            )

            Divider()
                .padding(.leading, 16 + 36 + 14)
                .opacity(0.38)

            SettingsNavRow(
                icon: "figure.stand",
                iconColor: Color(red: 0.25, green: 0.52, blue: 0.90),
                title: "Body Metrics",
                subtitle: "Height, weight & BMI",
                destination: ProfileSettingsView()
            )
        }
    }

    // MARK: - Section: Data & App

    private var dataSection: some View {
        SettingsSectionGroup(title: "Data & App") {
            SettingsNavRow(
                icon: "externaldrive.fill",
                iconColor: .purple,
                title: "Data Management",
                subtitle: "Export, clear & manage logs",
                destination: DataManagementView()
            )
        }
    }
}

// MARK: - Section Group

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

// MARK: - Navigation Row

private struct SettingsNavRow<D: View>: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String?
    let destination: D

    init(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        destination: D
    ) {
        self.icon = icon
        self.iconColor = iconColor
        self.title = title
        self.subtitle = subtitle
        self.destination = destination
    }

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(iconColor.opacity(0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(iconColor)
                }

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

// MARK: - Preview

#Preview {
    NavigationStack {
        SettingsView()
    }
    .environmentObject(AppState())
}
