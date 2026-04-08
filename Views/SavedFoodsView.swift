import SwiftUI

// MARK: - SavedFoodsView

struct SavedFoodsView: View {
    @ObservedObject private var favorites: LibraryFavoritesStore = .shared
    @Environment(\.colorScheme) private var cs

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var savedFoods: [Food101Entry] {
        Food101Service.shared.all.filter { favorites.isFavorite($0.id) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            if savedFoods.isEmpty {
                emptyState.padding(.top, 100)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(savedFoods) { entry in
                        NavigationLink(value: LibraryRoute.foodDetail(entry.id)) {
                            SavedFoodRow(entry: entry, cs: cs)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationTitle("Favourite Foods")
        .navigationBarTitleDisplayMode(.large)
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text("❤️").font(.system(size: 52))
            Text("No favourited food items yet")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
            Text("Tap the heart on any food or recipe\nto save it here.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 40)
    }
}

// MARK: - Row

private struct SavedFoodRow: View {
    let entry: Food101Entry
    let cs: ColorScheme

    @ObservedObject private var favorites: LibraryFavoritesStore = .shared

    private var surface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(cs == .dark
                          ? Color(red: 0.18, green: 0.18, blue: 0.21)
                          : Color(red: 0.94, green: 0.94, blue: 0.96))
                    .frame(width: 50, height: 50)
                if UIImage(named: entry.image) != nil {
                    Image(entry.image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 50, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                } else {
                    Text(entry.categoryEmoji).font(.system(size: 24))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(entry.label)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(entry.categoryDisplay)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Heart button — unfavourites inline without triggering navigation
            Button {
                favorites.toggle(entry.id)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } label: {
                Image(systemName: "heart.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color(red: 0.95, green: 0.34, blue: 0.34))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 4)

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: cs == .dark ? .black.opacity(0.28) : .black.opacity(0.05), radius: 6, y: 2)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack { SavedFoodsView() }
        .environmentObject(AppState())
        .environmentObject(TabNavigator())
}
