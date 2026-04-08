import SwiftUI

// MARK: - LibraryView

struct LibraryView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var logVM = LogViewModel(appState: AppState())
    @Environment(\.colorScheme) private var cs

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        VStack(spacing: 0) {
            LibraryHeaderView()
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {

                    NavigationLink {
                        RecentView(logVM: logVM)
                    } label: {
                        LibrarySectionCard(
                            emoji: "🕐",
                            iconColor: Color(red: 0.30, green: 0.56, blue: 0.98),
                            title: "Recent",
                            subtitle: "Foods you've viewed recently",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink {
                        SavedFoodsView(logVM: logVM)
                    } label: {
                        LibrarySectionCard(
                            emoji: "❤️",
                            iconColor: Color(red: 0.95, green: 0.34, blue: 0.34),
                            title: "Saved Foods",
                            subtitle: "Your favourites and custom items",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink {
                        RecipesView(logVM: logVM)
                    } label: {
                        LibrarySectionCard(
                            emoji: "👨‍🍳",
                            iconColor: Color(red: 0.25, green: 0.72, blue: 0.55),
                            title: "Recipes",
                            subtitle: "Browse and log 101 recipes",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink {
                        FoodDatabaseView(logVM: logVM)
                    } label: {
                        LibrarySectionCard(
                            emoji: "🔍",
                            iconColor: Color(red: 0.98, green: 0.62, blue: 0.18),
                            title: "Food Database",
                            subtitle: "Search and log from 101 foods",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink {
                        MacroCategoriesView(logVM: logVM)
                    } label: {
                        LibrarySectionCard(
                            emoji: "📊",
                            iconColor: Color(red: 0.60, green: 0.38, blue: 0.95),
                            title: "Macro Categories",
                            subtitle: "Browse foods by protein, carbs & fat",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { logVM.appState = appState }
    }
}

// MARK: - Header

private struct LibraryHeaderView: View {
    var body: some View {
        HStack(spacing: 10) {
            Text("📚")
                .font(.system(size: 24))

            Text("Library")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()
        }
    }
}

// MARK: - Section Card

// Caller provides tap behaviour (NavigationLink or Button).
// `emoji` is rendered as Text; `iconColor` tints the bubble background.
struct LibrarySectionCard: View {
    let emoji: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let badge: String?

    @Environment(\.colorScheme) private var cs

    private var cardSurface: Color {
        cs == .dark
            ? Color(red: 0.14, green: 0.14, blue: 0.16)
            : .white
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(iconColor.opacity(cs == .dark ? 0.18 : 0.12))
                    .frame(width: 48, height: 48)
                Text(emoji)
                    .font(.system(size: 22))
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)

                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.secondary.opacity(0.12)))
                    }
                }

                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(cardSurface)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.35) : .black.opacity(0.06),
                    radius: 10, y: 3
                )
        )
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

#Preview {
    NavigationStack { LibraryView() }
}
