import SwiftUI

// MARK: - FoodDetailView

struct FoodDetailView: View {
    let entry: Food101Entry
    let logVM: LogViewModel

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var cs
    @State private var portion: PortionSize = .medium
    @ObservedObject private var favorites: LibraryFavoritesStore = .shared

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var nutrition: Food101Nutrition { entry.nutrition(for: portion) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                heroImage.ignoresSafeArea(edges: .horizontal)

                VStack(spacing: 18) {
                    titleBlock
                    portionPicker
                    nutritionCard
                    logButton
                }
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 16)
            }
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { LibraryRecentStore.shared.record(entry.id) }
    }

    // MARK: - Hero

    @ViewBuilder
    private var heroImage: some View {
        ZStack {
            if UIImage(named: entry.image) != nil {
                Image(entry.image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 240)
                    .clipped()
            } else {
                LinearGradient(
                    colors: cs == .dark
                        ? [Color(red: 0.15, green: 0.15, blue: 0.19), Color(red: 0.10, green: 0.10, blue: 0.13)]
                        : [Color(red: 0.93, green: 0.93, blue: 0.96), Color(red: 0.86, green: 0.86, blue: 0.91)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(maxWidth: .infinity)
                .frame(height: 240)

                Text(entry.categoryEmoji)
                    .font(.system(size: 88))
            }
        }
    }

    // MARK: - Title Block

    private var titleBlock: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(entry.label)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(entry.categoryDisplay)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(spacing: 8) {
                Text(entry.categoryEmoji)
                    .font(.system(size: 34))
                Button {
                    favorites.toggle(entry.id)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: favorites.isFavorite(entry.id) ? "heart.fill" : "heart")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(favorites.isFavorite(entry.id)
                            ? Color(red: 0.95, green: 0.34, blue: 0.34)
                            : Color.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Portion Picker

    private var portionPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PORTION SIZE")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .kerning(0.5)

            Picker("Portion", selection: $portion) {
                ForEach(PortionSize.allCases) { p in
                    Text(p.rawValue).tag(p)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: - Nutrition Card (single unified card)

    private var cardSurface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var nutritionCard: some View {
        VStack(spacing: 0) {
            // Card header
            HStack {
                Text("NUTRITION INFO")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .kerning(0.5)
                Spacer()
                Text(portion.rawValue.uppercased() + " PORTION")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .kerning(0.3)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)

            Divider().opacity(cs == .dark ? 0.18 : 0.30)

            // Calories — prominent row
            nutritionRow(
                emoji: "🔥",
                label: "Calories",
                value: "\(nutrition.calories)",
                unit: "kcal",
                accent: Color(red: 0.98, green: 0.55, blue: 0.15),
                prominent: true
            )

            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)

            nutritionRow(
                emoji: "🥩",
                label: "Protein",
                value: macroString(nutrition.protein),
                unit: "g",
                accent: Color(red: 0.30, green: 0.56, blue: 0.98),
                prominent: false
            )

            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)

            nutritionRow(
                emoji: "🍞",
                label: "Carbs",
                value: macroString(nutrition.carbs),
                unit: "g",
                accent: Color(red: 0.98, green: 0.75, blue: 0.18),
                prominent: false
            )

            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)

            nutritionRow(
                emoji: "🥑",
                label: "Fats",
                value: macroString(nutrition.fats),
                unit: "g",
                accent: Color(red: 0.25, green: 0.72, blue: 0.55),
                prominent: false
            )
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(
            color: cs == .dark ? .black.opacity(0.28) : .black.opacity(0.06),
            radius: 10, y: 3
        )
    }

    private func nutritionRow(
        emoji: String,
        label: String,
        value: String,
        unit: String,
        accent: Color,
        prominent: Bool
    ) -> some View {
        HStack(spacing: 0) {
            // Emoji column — fixed width keeps all rows aligned
            Text(emoji)
                .font(.system(size: prominent ? 20 : 17))
                .frame(width: 52, alignment: .center)

            Text(label)
                .font(.system(
                    size: prominent ? 16 : 14,
                    weight: prominent ? .semibold : .regular
                ))
                .foregroundStyle(.primary)

            Spacer()

            // Value + unit right-aligned
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(
                        size: prominent ? 22 : 17,
                        weight: .bold,
                        design: .rounded
                    ))
                    .foregroundStyle(accent)
                Text(unit)
                    .font(.system(size: prominent ? 12 : 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.trailing, 16)
        }
        .padding(.vertical, prominent ? 14 : 11)
    }

    // MARK: - Log Button

    private var logButton: some View {
        Button {
            let n = nutrition
            logVM.addFood(
                name: entry.label,
                calories: n.calories,
                protein: n.protein,
                carbs: n.carbs,
                fats: n.fats
            )
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Spacer()
                Text("Add to Today's Log")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text("✅")
                    .font(.system(size: 15))
                Spacer()
            }
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.30, green: 0.56, blue: 0.98),
                        Color(red: 0.14, green: 0.36, blue: 0.88)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(
                color: Color(red: 0.14, green: 0.36, blue: 0.88).opacity(0.28),
                radius: 10, y: 4
            )
        }
        .buttonStyle(ScaleButtonStyle(scale: 0.97))
    }

    // MARK: - Helpers

    private func macroString(_ v: Double) -> String {
        v.rounded(.towardZero) == v ? "\(Int(v))" : String(format: "%.1f", v)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        FoodDetailView(
            entry: Food101Service.shared.all.first!,
            logVM: LogViewModel(appState: AppState())
        )
    }
}
