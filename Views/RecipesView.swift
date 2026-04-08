import SwiftUI

// MARK: - RecipesView

struct RecipesView: View {
    let logVM: LogViewModel

    @Environment(\.colorScheme) private var cs

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private let items: [Food101Entry] = Food101Service.shared.all

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(items) { entry in
                    if let recipe = RecipeService.shared.recipe(for: entry.id) {
                        NavigationLink {
                            RecipeDetailView(food: entry, recipe: recipe, logVM: logVM)
                        } label: {
                            RecipeCard(entry: entry, cs: cs)
                        }
                        .buttonStyle(.plain)
                    } else {
                        NavigationLink {
                            FoodDetailView(entry: entry, logVM: logVM)
                        } label: {
                            RecipeCard(entry: entry, cs: cs)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationTitle("Recipes")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Recipe Card

private struct RecipeCard: View {
    let entry: Food101Entry
    let cs: ColorScheme

    @ObservedObject private var favorites: LibraryFavoritesStore = .shared

    private var surface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var heroGradient: LinearGradient {
        let base = cs == .dark
            ? Color(red: 0.17, green: 0.17, blue: 0.20)
            : Color(red: 0.95, green: 0.95, blue: 0.97)
        let deep = cs == .dark
            ? Color(red: 0.12, green: 0.12, blue: 0.15)
            : Color(red: 0.88, green: 0.88, blue: 0.93)
        return LinearGradient(colors: [base, deep], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if UIImage(named: entry.image) != nil {
                        Image(entry.image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: 130)
                            .clipped()
                    } else {
                        ZStack {
                            heroGradient.frame(height: 130)
                            Text(entry.categoryEmoji).font(.system(size: 52))
                        }
                    }
                }
                .frame(height: 130)

                // Heart overlay
                Button {
                    favorites.toggle(entry.id)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: favorites.isFavorite(entry.id) ? "heart.fill" : "heart")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(favorites.isFavorite(entry.id)
                            ? Color(red: 0.95, green: 0.34, blue: 0.34)
                            : .white)
                        .shadow(color: .black.opacity(0.30), radius: 4)
                        .padding(10)
                }
                .buttonStyle(.plain)
            }
            .frame(height: 130)

            Text(entry.label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 11)
                .padding(.top, 10)
                .padding(.bottom, 12)
        }
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(
            color: cs == .dark ? .black.opacity(0.30) : .black.opacity(0.07),
            radius: 8, y: 2
        )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        RecipesView(logVM: LogViewModel(appState: AppState()))
    }
}
