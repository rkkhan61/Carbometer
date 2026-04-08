import SwiftUI

struct AppearanceSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @State private var selectedMode: AppearanceMode = .system
    @State private var showSavedBadge = false

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        VStack(spacing: 0) {
            SubpageHeaderView(title: "Appearance") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    appearanceCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            selectedMode = UserSettingsStore.shared.appearanceMode
        }
    }

    // MARK: - Appearance Card

    private var appearanceCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.purple.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Text("🎨")
                            .font(.system(size: 18))
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("App Theme")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Choose how Carbometer looks")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if showSavedBadge {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.system(size: 13))
                            Text("Saved")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.green)
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                Divider().opacity(0.4)

                // Mode options
                VStack(spacing: 0) {
                    appearanceOption(
                        mode: .system,
                        emoji: "⚙️",
                        title: "Follow System",
                        subtitle: "Matches your device setting"
                    )
                    Divider().padding(.leading, 52).opacity(0.28)
                    appearanceOption(
                        mode: .light,
                        emoji: "☀️",
                        title: "Light",
                        subtitle: "Always use light mode"
                    )
                    Divider().padding(.leading, 52).opacity(0.28)
                    appearanceOption(
                        mode: .dark,
                        emoji: "🌙",
                        title: "Dark",
                        subtitle: "Always use dark mode"
                    )
                }

                Text("Changes apply immediately across the app.")
                    .font(.caption2)
                    .foregroundStyle(Color.secondary.opacity(0.65))
                    .padding(.top, 2)
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private func appearanceOption(
        mode: AppearanceMode,
        emoji: String,
        title: String,
        subtitle: String
    ) -> some View {
        Button {
            guard selectedMode != mode else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            selectedMode = mode
            UserSettingsStore.shared.appearanceMode = mode
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                showSavedBadge = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
                withAnimation(.easeOut(duration: 0.25)) { showSavedBadge = false }
            }
        } label: {
            HStack(spacing: 14) {
                Text(emoji)
                    .font(.system(size: 20))
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if selectedMode == mode {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(.blue)
                } else {
                    Image(systemName: "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(Color.secondary.opacity(0.35))
                }
            }
            .padding(.vertical, 11)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        AppearanceSettingsView()
    }
    .environmentObject(AppState())
}
