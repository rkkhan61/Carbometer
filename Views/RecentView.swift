import SwiftUI

// MARK: - RecentView

struct RecentView: View {
    let logVM: LogViewModel

    @ObservedObject private var recents: LibraryRecentStore = .shared
    @Environment(\.colorScheme) private var cs

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var recentFoods: [Food101Entry] {
        recents.recentIDs.compactMap { id in
            Food101Service.shared.all.first { $0.id == id }
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            if recentFoods.isEmpty {
                emptyState.padding(.top, 100)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(recentFoods) { entry in
                        NavigationLink {
                            FoodDetailView(entry: entry, logVM: logVM)
                        } label: {
                            RecentFoodRow(entry: entry, cs: cs)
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
        .navigationTitle("Recent")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !recentFoods.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") {
                        recents.clear()
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Text("🕐").font(.system(size: 52))
            Text("No recent items")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
            Text("Foods you view will appear here\nfor quick access.")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.horizontal, 40)
    }
}

// MARK: - Row

private struct RecentFoodRow: View {
    let entry: Food101Entry
    let cs: ColorScheme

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

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(entry.medium.calories)")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text("kcal")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.tertiary)
                .padding(.leading, 2)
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
    NavigationStack {
        RecentView(logVM: LogViewModel(appState: AppState()))
    }
}
