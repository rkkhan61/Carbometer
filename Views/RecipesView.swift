import SwiftUI

struct RecipesView: View {
    @Environment(\.colorScheme) private var cs
    @State private var searchText = ""

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var filtered: [Food101Entry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return Food101Service.shared.all }
        return Food101Service.shared.all.filter {
            $0.label.lowercased().contains(q) ||
            $0.categoryDisplay.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 18) {
                ForEach(filtered) { entry in
                    let route: LibraryRoute = RecipeService.shared.recipe(for: entry.id) != nil
                        ? .recipeDetail(entry.id)
                        : .foodDetail(entry.id)

                    NavigationLink(value: route) {
                        RecipeRowCard(entry: entry)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 28)
        }
        .safeAreaInset(edge: .bottom) {
            Color.clear.frame(height: 132)
        }
        .background(pageBackground)
        .navigationTitle("Recipes")
        .navigationBarTitleDisplayMode(.large)
        .searchable(
            text: $searchText,
            prompt: "Search \(Food101Service.shared.all.count) recipes…"
        )
    }
}

private struct RecipeRowCard: View {
    let entry: Food101Entry

    @Environment(\.colorScheme) private var cs
    @ObservedObject private var favorites: LibraryFavoritesStore = .shared

    private var surface: LinearGradient {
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

    private var shadowColor: Color {
        cs == .dark ? .black.opacity(0.34) : .black.opacity(0.06)
    }

    private var placeholderGradient: LinearGradient {
        LinearGradient(
            colors: cs == .dark
                ? [Color(red: 0.18, green: 0.18, blue: 0.22), Color(red: 0.12, green: 0.12, blue: 0.16)]
                : [Color(red: 0.94, green: 0.94, blue: 0.97), Color(red: 0.87, green: 0.87, blue: 0.92)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .topTrailing) {
                ZStack {
                    if UIImage(named: entry.image) != nil {
                        Image(entry.image)
                            .resizable()
                            .scaledToFill()
                    } else {
                        placeholderGradient
                        Text(entry.categoryEmoji)
                            .font(.system(size: 38))
                    }

                    // Soft vignette for depth
                    LinearGradient(
                        colors: [Color.clear, Color.black.opacity(0.14)],
                        startPoint: .top, endPoint: .bottom
                    )
                }
                .frame(width: 132, height: 132)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 18))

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
                .padding(8)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(entry.label)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text(entry.categoryDisplay)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    Label("\(entry.medium.calories) kcal", systemImage: "flame.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.orange)

                    Text("Medium")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Color.secondary.opacity(0.10)))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
            .padding(.trailing, 6)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(surface)
                .shadow(color: shadowColor, radius: 10, y: 3)
        )
    }
}

#Preview {
    NavigationStack { RecipesView() }
        .environmentObject(AppState())
        .environmentObject(TabNavigator())
}
