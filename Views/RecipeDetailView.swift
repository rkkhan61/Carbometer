import SwiftUI

// MARK: - RecipeDetailView

struct RecipeDetailView: View {
    let food: Food101Entry
    let recipe: RecipeEntry
    let logVM: LogViewModel

    @Environment(\.colorScheme) private var cs
    @ObservedObject private var favorites: LibraryFavoritesStore = .shared
    @State private var portion: PortionSize = .medium

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var cardSurface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var nutrition: Food101Nutrition { food.nutrition(for: portion) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 0) {
                heroImage.ignoresSafeArea(edges: .horizontal)

                VStack(spacing: 18) {
                    titleBlock
                    infoChips
                    descriptionBlock
                    ingredientsCard
                    stepsCard
                    nutritionDivider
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
        .onAppear { LibraryRecentStore.shared.record(food.id) }
    }

    // MARK: Hero

    @ViewBuilder
    private var heroImage: some View {
        ZStack {
            if UIImage(named: food.image) != nil {
                Image(food.image)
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
                Text(food.categoryEmoji).font(.system(size: 88))
            }
        }
    }

    // MARK: Title + heart

    private var titleBlock: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(food.label)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Text(food.categoryDisplay)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(spacing: 8) {
                Text(food.categoryEmoji).font(.system(size: 34))
                Button {
                    favorites.toggle(food.id)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: favorites.isFavorite(food.id) ? "heart.fill" : "heart")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(favorites.isFavorite(food.id)
                            ? Color(red: 0.95, green: 0.34, blue: 0.34)
                            : Color.secondary)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Info chips

    private var infoChips: some View {
        HStack(spacing: 10) {
            RecipeInfoChip(emoji: "👥", label: "\(recipe.servings) servings")
            RecipeInfoChip(emoji: "⏱️", label: "\(recipe.prepMinutes)m prep")
            RecipeInfoChip(emoji: "🍳", label: "\(recipe.cookMinutes)m cook")
            Spacer()
        }
    }

    // MARK: Description

    private var descriptionBlock: some View {
        Text(recipe.description)
            .font(.system(size: 14))
            .foregroundStyle(.secondary)
            .lineSpacing(4)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Ingredients

    private var ingredientsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("INGREDIENTS")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .kerning(0.5)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 12)

            Divider().opacity(cs == .dark ? 0.18 : 0.30)

            ForEach(recipe.ingredients.indices, id: \.self) { idx in
                HStack(alignment: .top, spacing: 10) {
                    Text("•")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(red: 0.25, green: 0.72, blue: 0.55))
                        .frame(width: 14, alignment: .center)
                    Text(recipe.ingredients[idx])
                        .font(.system(size: 14))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                if idx < recipe.ingredients.count - 1 {
                    Divider().padding(.leading, 40).opacity(cs == .dark ? 0.10 : 0.18)
                }
            }

            Spacer(minLength: 4)
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: cs == .dark ? .black.opacity(0.28) : .black.opacity(0.06), radius: 10, y: 3)
    }

    // MARK: Steps

    private var stepsCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("STEPS")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .kerning(0.5)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 12)

            Divider().opacity(cs == .dark ? 0.18 : 0.30)

            ForEach(recipe.steps.indices, id: \.self) { idx in
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.30, green: 0.56, blue: 0.98).opacity(cs == .dark ? 0.18 : 0.12))
                            .frame(width: 26, height: 26)
                        Text("\(idx + 1)")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 0.30, green: 0.56, blue: 0.98))
                    }
                    Text(recipe.steps[idx])
                        .font(.system(size: 14))
                        .foregroundStyle(.primary)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                if idx < recipe.steps.count - 1 {
                    Divider().padding(.leading, 54).opacity(cs == .dark ? 0.10 : 0.18)
                }
            }

            Spacer(minLength: 4)
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: cs == .dark ? .black.opacity(0.28) : .black.opacity(0.06), radius: 10, y: 3)
    }

    // MARK: Nutrition divider

    private var nutritionDivider: some View {
        HStack(spacing: 10) {
            VStack { Divider().opacity(0.3) }
            Text("NUTRITION")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.tertiary)
                .kerning(0.5)
                .fixedSize()
            VStack { Divider().opacity(0.3) }
        }
    }

    // MARK: Portion picker

    private var portionPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PORTION SIZE")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
                .kerning(0.5)
            Picker("Portion", selection: $portion) {
                ForEach(PortionSize.allCases) { p in Text(p.rawValue).tag(p) }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: Nutrition card

    private var nutritionCard: some View {
        VStack(spacing: 0) {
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

            nutRow(emoji: "🔥", label: "Calories", value: "\(nutrition.calories)", unit: "kcal",
                   accent: Color(red: 0.98, green: 0.55, blue: 0.15), prominent: true)
            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)
            nutRow(emoji: "🥩", label: "Protein", value: fmt(nutrition.protein), unit: "g",
                   accent: Color(red: 0.30, green: 0.56, blue: 0.98), prominent: false)
            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)
            nutRow(emoji: "🍞", label: "Carbs", value: fmt(nutrition.carbs), unit: "g",
                   accent: Color(red: 0.98, green: 0.75, blue: 0.18), prominent: false)
            Divider().padding(.leading, 52).opacity(cs == .dark ? 0.12 : 0.20)
            nutRow(emoji: "🥑", label: "Fats", value: fmt(nutrition.fats), unit: "g",
                   accent: Color(red: 0.25, green: 0.72, blue: 0.55), prominent: false)
        }
        .background(cardSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: cs == .dark ? .black.opacity(0.28) : .black.opacity(0.06), radius: 10, y: 3)
    }

    private func nutRow(
        emoji: String, label: String, value: String, unit: String,
        accent: Color, prominent: Bool
    ) -> some View {
        HStack(spacing: 0) {
            Text(emoji)
                .font(.system(size: prominent ? 20 : 17))
                .frame(width: 52, alignment: .center)
            Text(label)
                .font(.system(size: prominent ? 16 : 14, weight: prominent ? .semibold : .regular))
                .foregroundStyle(.primary)
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: prominent ? 22 : 17, weight: .bold, design: .rounded))
                    .foregroundStyle(accent)
                Text(unit)
                    .font(.system(size: prominent ? 12 : 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.trailing, 16)
        }
        .padding(.vertical, prominent ? 14 : 11)
    }

    // MARK: Log button

    private var logButton: some View {
        Button {
            let n = nutrition
            logVM.addFood(name: food.label, calories: n.calories,
                          protein: n.protein, carbs: n.carbs, fats: n.fats)
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } label: {
            HStack(spacing: 8) {
                Spacer()
                Text("Add to Today's Log")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Text("✅").font(.system(size: 15))
                Spacer()
            }
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Color(red: 0.30, green: 0.56, blue: 0.98), Color(red: 0.14, green: 0.36, blue: 0.88)],
                    startPoint: .leading, endPoint: .trailing
                )
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color(red: 0.14, green: 0.36, blue: 0.88).opacity(0.28), radius: 10, y: 4)
        }
        .buttonStyle(ScaleButtonStyle(scale: 0.97))
    }

    private func fmt(_ v: Double) -> String {
        v.rounded(.towardZero) == v ? "\(Int(v))" : String(format: "%.1f", v)
    }
}

// MARK: - Info Chip

private struct RecipeInfoChip: View {
    let emoji: String
    let label: String

    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 5) {
            Text(emoji).font(.system(size: 13))
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(cs == .dark
                ? Color(red: 0.18, green: 0.18, blue: 0.22)
                : Color(red: 0.92, green: 0.92, blue: 0.95))
        )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        if let food = Food101Service.shared.all.first,
           let recipe = RecipeService.shared.recipe(for: food.id) {
            RecipeDetailView(food: food, recipe: recipe,
                             logVM: LogViewModel(appState: AppState()))
        }
    }
}
