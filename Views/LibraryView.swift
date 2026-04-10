import SwiftUI

// MARK: - Library Navigation Route
//
// All push navigation inside the Library tab flows through this single enum.
// Every view in the stack uses NavigationLink(value: LibraryRoute.xxx) and the
// single .navigationDestination(for: LibraryRoute.self) handler below resolves them.
// This lets TabNavigator reset the NavigationPath to pop everything to root smoothly.

enum LibraryRoute: Hashable {
    case recipes
    case foodDatabase
    case savedFoods
    case recent
    case macroCategories
    case macroCategory(MacroCategory)
    case foodDetail(String)    // food.id
    case recipeDetail(String)  // food.id == recipe.id
}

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
                    NavigationLink(value: LibraryRoute.recent) {
                        LibrarySectionCard(
                            emoji: "🕐",
                            iconColor: Color(red: 0.30, green: 0.56, blue: 0.98),
                            title: "Recent",
                            subtitle: "Food items you've viewed recently",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink(value: LibraryRoute.savedFoods) {
                        LibrarySectionCard(
                            emoji: "❤️",
                            iconColor: Color(red: 0.95, green: 0.34, blue: 0.34),
                            title: "Favourite Foods",
                            subtitle: "Your favourites and custom items",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink(value: LibraryRoute.recipes) {
                        LibrarySectionCard(
                            emoji: "👨‍🍳",
                            iconColor: Color(red: 0.25, green: 0.72, blue: 0.55),
                            title: "Recipes",
                            subtitle: "Browse and log your fave recipes",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink(value: LibraryRoute.foodDatabase) {
                        LibrarySectionCard(
                            emoji: "🔍",
                            iconColor: Color(red: 0.98, green: 0.62, blue: 0.18),
                            title: "Food Database",
                            subtitle: "Search the food database",
                            badge: nil
                        )
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))

                    NavigationLink(value: LibraryRoute.macroCategories) {
                        LibrarySectionCard(
                            emoji: "📊",
                            iconColor: Color(red: 0.60, green: 0.38, blue: 0.95),
                            title: "Macro Categories",
                            subtitle: "Browse foods by their macros",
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
        // Single destination handler for the entire Library navigation stack
        .navigationDestination(for: LibraryRoute.self) { route in
            libraryDestination(route)
        }
    }

    // MARK: - Destination resolver

    @ViewBuilder
    private func libraryDestination(_ route: LibraryRoute) -> some View {
        switch route {
        case .recent:
            RecentView()
        case .savedFoods:
            SavedFoodsView()
        case .recipes:
            RecipesView()
        case .foodDatabase:
            FoodDatabaseView()
        case .macroCategories:
            MacroCategoriesView()
        case .macroCategory(let cat):
            MacroCategoryFoodsView(category: cat)
        case .foodDetail(let id):
            if let food = Food101Service.shared.all.first(where: { $0.id == id }) {
                FoodDetailView(entry: food, logVM: logVM)
            }
        case .recipeDetail(let id):
            if let food = Food101Service.shared.all.first(where: { $0.id == id }),
               let recipe = RecipeService.shared.recipe(for: id) {
                RecipeDetailView(food: food, recipe: recipe, logVM: logVM)
            }
        }
    }
}

// MARK: - Header

private struct LibraryHeaderView: View {
    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.blue.opacity(cs == .dark ? 0.20 : 0.10))
                    .frame(width: 38, height: 38)
                Text("📚")
                    .font(.system(size: 20))
            }

            Text("Library")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()
        }
    }
}

// MARK: - Section Card

struct LibrarySectionCard: View {
    let emoji: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let badge: String?

    @Environment(\.colorScheme) private var cs

    private var cardSurface: LinearGradient {
        cs == .dark
            ? LinearGradient(
                colors: [Color(red: 0.17, green: 0.17, blue: 0.19), Color(red: 0.13, green: 0.13, blue: 0.15)],
                startPoint: .topLeading, endPoint: .bottomTrailing
              )
            : LinearGradient(
                colors: [.white, Color(red: 0.97, green: 0.97, blue: 0.99)],
                startPoint: .topLeading, endPoint: .bottomTrailing
              )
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
        .environmentObject(AppState())
        .environmentObject(TabNavigator())
}
