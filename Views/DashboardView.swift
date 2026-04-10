import SwiftUI

// MARK: - DashboardView

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var cs
    /// false = show calories remaining, true = show calories eaten
    @State private var showConsumed = false

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        VStack(spacing: 0) {
            HomeHeaderView()
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            CalendarStripView()
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

            Divider().opacity(cs == .dark ? 0.18 : 0.35)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    CalorieCardView(showConsumed: $showConsumed)
                    MacroRowView(showConsumed: showConsumed)
                    SwipeCardsSectionView()
                    LoggedItemsSectionView()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Home Header

private struct HomeHeaderView: View {
    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.blue.opacity(cs == .dark ? 0.35 : 0.20),
                                Color.blue.opacity(cs == .dark ? 0.15 : 0.08)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 40, height: 40)

                Image("carbometer_icon")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 28, height: 28)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Carbometer")
                    .font(.system(size: 22, weight: .bold, design: .rounded))

                Text(greeting)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h >= 20 || h < 6 { return "Good night 😴" }
        if h < 12 { return "Good morning ☕️" }
        if h < 17 { return "Good afternoon ☀️" }
        return "Good evening 🌆"
    }
}

// MARK: - Calendar Strip

private struct CalendarStripView: View {
    @EnvironmentObject private var appState: AppState

    private var days: [DaySummary] { WeeklyLogService.last7Days() }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.dateString) { day in
                let selected = Calendar.current.isDate(day.date, inSameDayAs: appState.selectedDate)
                DayCellView(
                    day: day,
                    isSelected: selected,
                    goal: appState.goals.dailyCalorieGoal
                ) {
                    appState.selectedDate = Calendar.current.startOfDay(for: day.date)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct DayCellView: View {
    let day: DaySummary
    let isSelected: Bool
    let goal: Int
    let onTap: () -> Void

    private static let weekdayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f
    }()
    private static let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "d"; return f
    }()

    private var ringProgress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(day.totalCalories) / Double(goal), 1)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 5) {
                Text(Self.weekdayFmt.string(from: day.date))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(isSelected ? Color.blue : .secondary)

                ZStack {
                    Circle()
                        .fill(isSelected ? Color.blue.opacity(0.12) : Color.clear)

                    Circle()
                        .stroke(Color.gray.opacity(0.15), lineWidth: 2.5)

                    Circle()
                        .trim(from: 0, to: ringProgress)
                        .stroke(
                            isSelected ? Color.blue : Color.gray.opacity(0.45),
                            style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.3), value: ringProgress)

                    Text(Self.dayFmt.string(from: day.date))
                        .font(.system(size: 11, weight: isSelected ? .bold : .regular))
                        .foregroundStyle(isSelected ? Color.blue : .primary)
                }
                .frame(width: 34, height: 34)
            }
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Calorie Hero Card

private struct CalorieCardView: View {
    @EnvironmentObject private var appState: AppState
    @Binding var showConsumed: Bool

    private var consumed: Int { appState.log.totalCalories }
    private var goal: Int { appState.goals.dailyCalorieGoal }
    private var remaining: Int { max(goal - consumed, 0) }
    private var progress: Double { min(Double(consumed) / Double(max(goal, 1)), 1) }
    private var displayCalories: Int { showConsumed ? consumed : remaining }

    // 🔴 → 🟠 → 🟡 → 🟢
    private var ringColor: Color {
        switch progress {
        case ..<0.25: return Color(red: 0.88, green: 0.27, blue: 0.27)
        case ..<0.55: return Color(red: 0.95, green: 0.55, blue: 0.15)
        case ..<0.80: return Color(red: 0.80, green: 0.74, blue: 0.18)
        default:      return Color(red: 0.22, green: 0.70, blue: 0.44)
        }
    }

    // Softer blue gradient (reduced intensity)
    private var blueGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.30, green: 0.56, blue: 0.92),
                Color(red: 0.62, green: 0.74, blue: 0.92)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // show only after some progress
    private var shouldShowMotivation: Bool {
        consumed > 0
    }
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(blueGradient)
                .shadow(color: Color.blue.opacity(0.18), radius: 18, y: 8)

            HStack(spacing: 20) {

                // 🔵 Ring
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        showConsumed.toggle()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.16), lineWidth: 15)

                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(ringColor, style: StrokeStyle(lineWidth: 15, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .shadow(color: ringColor.opacity(0.45), radius: 6, y: 2)
                            .animation(.easeInOut(duration: 0.4), value: progress)
                            .animation(.easeInOut(duration: 0.35), value: ringColor)

                        VStack(spacing: 2) {
                            Text("\(displayCalories)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .contentTransition(.numericText())
                                .animation(.easeInOut(duration: 0.22), value: displayCalories)

                            Text(showConsumed ? "eaten" : "left")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .frame(width: 120, height: 120)
                }
                .buttonStyle(.plain)

                // 🔵 Right side
                VStack(alignment: .leading, spacing: 12) {

                    Text(showConsumed ? "Calories Eaten" : "Calories Left")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white.opacity(0.92))

                    Text("Goal: \(goal) kcal")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.72))

                    VStack(spacing: 8) {
                        StatPill(icon: "🎯", label: "Goal", value: "\(goal)")
                        StatPill(icon: "⏳", label: "Left", value: "\(remaining)")
                    }

                    if shouldShowMotivation {
                        Text(motivationalText)
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.84))
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }

                Spacer()
            }
            .padding(20)
        }
        .animation(.spring(response: 0.38, dampingFraction: 0.80), value: shouldShowMotivation)
    }

    private var motivationalText: String {
        if consumed >= goal { return "Goal reached 🎉" }
        if progress < 0.33 { return "Great start 🌱" }
        if progress < 0.75 { return "On track 📈" }
        return "Almost there 🚀"
    }
}

private struct StatPill: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 6) {
            Text(icon)
            Text(label)
                .opacity(0.8)
            Text(value)
                .fontWeight(.semibold)
        }
        .font(.system(size: 12))
        .foregroundColor(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.18))
        .clipShape(Capsule())
    }
}

// MARK: - Macro Row

private struct MacroRowView: View {
    @EnvironmentObject private var appState: AppState
    let showConsumed: Bool

    private var cal: Int { appState.goals.dailyCalorieGoal }
    private var proteinGoal: Int { max(Int(Double(cal) * 0.30 / 4), 1) }
    private var carbsGoal:  Int { max(Int(Double(cal) * 0.45 / 4), 1) }
    private var fatsGoal:   Int { max(Int(Double(cal) * 0.25 / 9), 1) }

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        HStack(spacing: 10) {
            MacroCardView(name: "Protein", icon: "🥩",
                          consumed: Int(appState.log.totalProtein), goal: proteinGoal,
                          accent: proteinColor, showConsumed: showConsumed)
            MacroCardView(name: "Carbs",   icon: "🍞",
                          consumed: Int(appState.log.totalCarbs),   goal: carbsGoal,
                          accent: carbsColor,   showConsumed: showConsumed)
            MacroCardView(name: "Fat",     icon: "🥑",
                          consumed: Int(appState.log.totalFats),    goal: fatsGoal,
                          accent: fatsColor,    showConsumed: showConsumed)
        }
    }
}

private struct MacroCardView: View {
    let name: String
    let icon: String
    let consumed: Int
    let goal: Int
    let accent: Color
    let showConsumed: Bool
    @Environment(\.colorScheme) private var cs

    private var displayValue: Int { showConsumed ? consumed : max(goal - consumed, 0) }
    private var progress: Double { min(Double(consumed) / Double(goal), 1) }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(cs == .dark ? Color(white: 0.15) : Color.white)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.05),
                    radius: cs == .dark ? 8 : 10,
                    y: cs == .dark ? 2 : 3
                )

            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(cs == .dark ? 0.20 : 0.13), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.4), value: progress)
                    Text(icon)
                        .font(.system(size: 16))
                }
                .frame(width: 46, height: 46)

                VStack(spacing: 2) {
                    Text("\(displayValue)g")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                        .animation(.easeInOut(duration: 0.22), value: displayValue)
                    Text(name)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text("of \(goal)g")
                        .font(.system(size: 9))
                        .foregroundStyle(Color.secondary.opacity(0.65))
                }
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Swipe Cards Section

private struct SwipeCardsSectionView: View {
    @EnvironmentObject private var appState: AppState
    @State private var waterGlasses = 0
    @State private var carouselPage = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quick Log")
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 2)

            TabView(selection: $carouselPage) {
                WaterCardView(glasses: $waterGlasses)
                    .tag(0)
                ComingSoonCardView()
                    .tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 86)

            CarouselDotsView(count: 2, current: carouselPage)
                .frame(maxWidth: .infinity)
        }
        .onAppear { loadWater() }
        .onChange(of: appState.selectedDate) { _, _ in loadWater() }
        .onChange(of: appState.resetVersion) { _, _ in loadWater() }
        .onChange(of: waterGlasses) { _, newValue in
            LocalWaterStore.shared.setGlasses(newValue, for: appState.selectedDate)
        }
    }

    private func loadWater() {
        waterGlasses = LocalWaterStore.shared.glasses(for: appState.selectedDate)
    }
}

private struct CarouselDotsView: View {
    let count: Int
    let current: Int
    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                let active = i == current
                Capsule()
                    .fill(
                        active
                            ? Color.primary.opacity(cs == .dark ? 0.75 : 0.60)
                            : Color.primary.opacity(cs == .dark ? 0.18 : 0.14)
                    )
                    .frame(width: active ? 18 : 6, height: 6)
                    .animation(.spring(response: 0.30, dampingFraction: 0.70), value: active)
            }
        }
    }
}

private struct WaterCardView: View {
    @Binding var glasses: Int
    @Environment(\.colorScheme) private var cs
    private let glassGoal = 8
    private let blue = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(cs == .dark ? Color(white: 0.15) : Color.white)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.05),
                    radius: cs == .dark ? 8 : 10, y: cs == .dark ? 2 : 3
                )

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(blue.opacity(cs == .dark ? 0.18 : 0.10))
                        .frame(width: 50, height: 50)
                    Text("💧")
                        .font(.system(size: 24))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Water")
                        .font(.system(size: 15, weight: .semibold))
                    Text("\(glasses) of \(glassGoal) glasses")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.gray.opacity(cs == .dark ? 0.18 : 0.10))
                            Capsule()
                                .fill(blue.opacity(0.65))
                                .frame(width: geo.size.width * min(Double(glasses) / Double(glassGoal), 1))
                                .animation(.spring(response: 0.35, dampingFraction: 0.75), value: glasses)
                        }
                    }
                    .frame(height: 4)
                }

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        if glasses > 0 {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { glasses -= 1 }
                        }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(glasses > 0 ? blue.opacity(0.55) : Color.gray.opacity(0.2))
                    }
                    .buttonStyle(.plain)

                    Button {
                        if glasses < 20 {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { glasses += 1 }
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(blue)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 2)
    }
}

private struct ComingSoonCardView: View {
    @Environment(\.colorScheme) private var cs

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(cs == .dark ? Color(white: 0.15) : Color.white)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.05),
                    radius: cs == .dark ? 8 : 10, y: cs == .dark ? 2 : 3
                )

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(cs == .dark ? 0.14 : 0.07))
                        .frame(width: 50, height: 50)
                    Text("✨")
                        .font(.system(size: 22))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("More Coming Soon")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Additional quick-log features")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - Logged Items

private struct LoggedItemsSectionView: View {
    @EnvironmentObject private var appState: AppState

    private var sectionTitle: String {
        Calendar.current.isDateInToday(appState.selectedDate)
            ? "Today's Log"
            : "\(Self.dateFmt.string(from: appState.selectedDate)) Log"
    }
    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(sectionTitle)
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                if !appState.log.items.isEmpty {
                    let n = appState.log.items.count
                    Text("\(n) item\(n == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 2)

            if appState.log.items.isEmpty {
                EmptyLogView()
            } else {
                VStack(spacing: 8) {
                    ForEach(appState.log.items) { item in
                        LoggedItemRowView(item: item) {
                            withAnimation(.easeOut(duration: 0.2)) {
                                appState.log.items.removeAll { $0.id == item.id }
                            }
                        }
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 6)),
                            removal: .opacity
                        ))
                    }
                }
            }
        }
    }
}

private struct EmptyLogView: View {
    @Environment(\.colorScheme) private var cs

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(cs == .dark ? Color(white: 0.14) : Color.white)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.35) : .black.opacity(0.04),
                    radius: cs == .dark ? 8 : 10, y: cs == .dark ? 2 : 3
                )

            VStack(spacing: 10) {
                Text("🍽️")
                    .font(.system(size: 34))
                    .opacity(0.45)
                Text("Nothing logged yet")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("Tap ➕ to add your first item")
                    .font(.caption)
                    .foregroundStyle(Color.secondary.opacity(0.55))
            }
            .padding(32)
        }
    }
}

private struct LoggedItemRowView: View {
    let item: FoodItem
    let onDelete: () -> Void
    @Environment(\.colorScheme) private var cs

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    private var rowSurface: LinearGradient {
        cs == .dark
            ? LinearGradient(
                colors: [Color(white: 0.17), Color(white: 0.13)],
                startPoint: .topLeading, endPoint: .bottomTrailing
              )
            : LinearGradient(
                colors: [.white, Color(red: 0.97, green: 0.97, blue: 0.99)],
                startPoint: .topLeading, endPoint: .bottomTrailing
              )
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(rowSurface)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.35) : .black.opacity(0.05),
                    radius: cs == .dark ? 6 : 9, y: cs == .dark ? 2 : 3
                )

            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.blue.opacity(cs == .dark ? 0.14 : 0.07))
                        .frame(width: 38, height: 38)
                    Text("🍴")
                        .font(.system(size: 20))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.name)
                        .font(.system(size: 14, weight: .medium))
                        .lineLimit(1)
                    Text("\(item.calories) kcal")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if item.protein > 0 || item.carbs > 0 || item.fats > 0 {
                    HStack(spacing: 4) {
                        if item.protein > 0 {
                            MacroPillView(value: Int(item.protein), accent: proteinColor, letter: "P")
                        }
                        if item.carbs > 0 {
                            MacroPillView(value: Int(item.carbs), accent: carbsColor, letter: "C")
                        }
                        if item.fats > 0 {
                            MacroPillView(value: Int(item.fats), accent: fatsColor, letter: "F")
                        }
                    }
                }

                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.red.opacity(0.50))
                        .padding(8)
                        .background(Color.red.opacity(cs == .dark ? 0.10 : 0.06))
                        .clipShape(Circle())
                }
                .buttonStyle(ScaleButtonStyle(scale: 0.88))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
    }
}

private struct MacroPillView: View {
    let value: Int
    let accent: Color
    let letter: String

    var body: some View {
        HStack(spacing: 2) {
            Text(letter)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(accent)
            Text("\(value)")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(accent.opacity(0.8))
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(accent.opacity(0.10))
        .clipShape(Capsule())
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
