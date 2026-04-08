import SwiftUI

// MARK: - Macro Category Model

enum MacroCategory: String, CaseIterable, Identifiable {
    case highProtein = "High Protein"
    case lowCarb     = "Low Carb"
    case healthyFats = "Healthy Fats"
    case lowCalorie  = "Low Calorie"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .highProtein: "💪"
        case .lowCarb:     "🥦"
        case .healthyFats: "🥑"
        case .lowCalorie:  "🌿"
        }
    }

    var subtitle: String {
        switch self {
        case .highProtein: "≥ 20g protein per serving"
        case .lowCarb:     "≤ 15g carbs per serving"
        case .healthyFats: "≥ 15g fats per serving"
        case .lowCalorie:  "≤ 300 kcal per serving"
        }
    }

    var accentColor: Color {
        switch self {
        case .highProtein: Color(red: 0.30, green: 0.56, blue: 0.98)
        case .lowCarb:     Color(red: 0.25, green: 0.72, blue: 0.55)
        case .healthyFats: Color(red: 0.98, green: 0.75, blue: 0.18)
        case .lowCalorie:  Color(red: 0.40, green: 0.80, blue: 0.45)
        }
    }

    func matches(_ entry: Food101Entry) -> Bool {
        let m = entry.medium
        switch self {
        case .highProtein: return m.protein >= 20
        case .lowCarb:     return m.carbs <= 15
        case .healthyFats: return m.fats >= 15
        case .lowCalorie:  return m.calories <= 300
        }
    }
}

// MARK: - MacroCategoriesView

struct MacroCategoriesView: View {
    let logVM: LogViewModel

    @Environment(\.colorScheme) private var cs

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                ForEach(MacroCategory.allCases) { category in
                    NavigationLink {
                        MacroCategoryFoodsView(category: category, logVM: logVM)
                    } label: {
                        MacroCategoryCard(category: category)
                    }
                    .buttonStyle(ScaleButtonStyle(scale: 0.97))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationTitle("Macro Categories")
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - Category Card

private struct MacroCategoryCard: View {
    let category: MacroCategory

    @Environment(\.colorScheme) private var cs

    private var surface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var count: Int {
        Food101Service.shared.all.filter { category.matches($0) }.count
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(category.accentColor.opacity(cs == .dark ? 0.18 : 0.12))
                    .frame(width: 48, height: 48)
                Text(category.emoji).font(.system(size: 22))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(category.rawValue)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(category.subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(count)")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(category.accentColor)
                Text("foods")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.tertiary)
                .padding(.leading, 4)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(surface)
                .shadow(color: cs == .dark ? .black.opacity(0.35) : .black.opacity(0.06), radius: 10, y: 3)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - MacroCategoryFoodsView

struct MacroCategoryFoodsView: View {
    let category: MacroCategory
    let logVM: LogViewModel

    @Environment(\.colorScheme) private var cs

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var foods: [Food101Entry] {
        Food101Service.shared.all
            .filter { category.matches($0) }
            .sorted { $0.medium.calories < $1.medium.calories }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 8) {
                ForEach(foods) { entry in
                    NavigationLink {
                        FoodDetailView(entry: entry, logVM: logVM)
                    } label: {
                        MacroFoodRow(entry: entry, category: category, cs: cs)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        .background(pageBackground)
        .navigationTitle(category.emoji + " " + category.rawValue)
        .navigationBarTitleDisplayMode(.large)
    }
}

// MARK: - MacroFoodRow

private struct MacroFoodRow: View {
    let entry: Food101Entry
    let category: MacroCategory
    let cs: ColorScheme

    private var surface: Color {
        cs == .dark ? Color(red: 0.14, green: 0.14, blue: 0.16) : .white
    }

    private var highlightValue: String {
        let m = entry.medium
        switch category {
        case .highProtein: return "\(Int(m.protein))g protein"
        case .lowCarb:     return "\(Int(m.carbs))g carbs"
        case .healthyFats: return "\(Int(m.fats))g fats"
        case .lowCalorie:  return "\(m.calories) kcal"
        }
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

            Text(highlightValue)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(category.accentColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(Capsule().fill(category.accentColor.opacity(cs == .dark ? 0.16 : 0.10)))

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
        MacroCategoriesView(logVM: LogViewModel(appState: AppState()))
    }
}
