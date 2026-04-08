import SwiftUI

// MARK: - RecipesView

struct RecipesView: View {
    @Environment(\.colorScheme) private var cs
    @State private var searchText = ""

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var filtered: [Food101Entry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return Food101Service.shared.all }
        return Food101Service.shared.all.filter { $0.label.lowercased().contains(q) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(filtered) { entry in
                    let route: LibraryRoute = RecipeService.shared.recipe(for: entry.id) != nil
                        ? .recipeDetail(entry.id)
                        : .foodDetail(entry.id)
                    NavigationLink(value: route) {
                        RecipeCard(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationTitle("Recipes")
        .navigationBarTitleDisplayMode(.large)
        .searchable(
            text: $searchText,
            prompt: "Search \(Food101Service.shared.all.count) recipes…"
        )
    }
}

// MARK: - Recipe Card

private struct RecipeCard: View {
    let entry: Food101Entry

    @Environment(\.colorScheme) private var cs
    @ObservedObject private var favorites: LibraryFavoritesStore = .shared

    private var surface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var placeholderGradient: LinearGradient {
        LinearGradient(
            colors: cs == .dark
                ? [Color(red: 0.18, green: 0.18, blue: 0.22), Color(red: 0.12, green: 0.12, blue: 0.16)]
                : [Color(red: 0.94, green: 0.94, blue: 0.97), Color(red: 0.87, green: 0.87, blue: 0.92)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // ── Hero ──────────────────────────────────────────────────────────
            ZStack(alignment: .topTrailing) {
                // Image or emoji placeholder — frame + clipped on the ZStack prevents overflow
                ZStack {
                    if UIImage(named: entry.image) != nil {
                        Image(entry.image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        placeholderGradient
                        Text(entry.categoryEmoji)
                            .font(.system(size: 52))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 160)
                .clipped()

                // Heart toggle — floats over image
                Button {
                    favorites.toggle(entry.id)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    ZStack {
                        Circle()
                            .fill(.black.opacity(0.28))
                            .frame(width: 30, height: 30)
                        Image(systemName: favorites.isFavorite(entry.id) ? "heart.fill" : "heart")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(
                                favorites.isFavorite(entry.id)
                                    ? Color(red: 0.95, green: 0.34, blue: 0.34)
                                    : .white
                            )
                    }
                }
                .buttonStyle(.plain)
                .padding(10)
            }

            // ── Title ─────────────────────────────────────────────────────────
            Text(entry.label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 13)
        }
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(
            color: cs == .dark ? .black.opacity(0.32) : .black.opacity(0.08),
            radius: 10, y: 3
        )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack { RecipesView() }
        .environmentObject(AppState())
        .environmentObject(TabNavigator())
}
