import SwiftUI

// MARK: - DashboardView

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState
    /// false = show calories remaining, true = show calories eaten
    @State private var showConsumed = false

    var body: some View {
        VStack(spacing: 0) {
            // Custom branded header — replaces the navigation bar title
            HomeHeaderView()
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            // Calendar strip is outside the ScrollView so its tap gestures
            // are never intercepted by the scroll pan recognizer.
            CalendarStripView()
                .padding(.horizontal, 16)
                .padding(.bottom, 6)

            Divider()
                .opacity(0.35)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    CalorieCardView(showConsumed: $showConsumed)
                    MacroRowView(showConsumed: showConsumed)
                    SwipeCardsSectionView()
                    LoggedItemsSectionView()
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 28)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        // Hide the NavigationStack bar — we use our own header instead
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Home Header

private struct HomeHeaderView: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "fork.knife.circle.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.tertiary)

            Text("Carbometer")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()

            Text(greeting)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        if h >= 20 || h < 6 { return "Good night 😴🌙" } // 8 PM to 6 AM
        if h < 12 { return "Good morning 🌅☕️" }       // 6 AM to 12 PM
        if h < 17 { return "Good afternoon ☀️😎" }    // 12 PM to 5 PM
        return "Good evening 🌆🍷"                     // 5 PM to 8 PM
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
                            isSelected ? Color.blue : Color.gray.opacity(0.5),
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

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.07), radius: 14, y: 5)

            HStack(spacing: 20) {
                // Tappable ring — tapping it toggles the display mode
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        showConsumed.toggle()
                    }
                } label: {
                    ZStack {
                        // Track
                        Circle()
                            .stroke(Color.gray.opacity(0.1), lineWidth: 15)
                        // Filled progress
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(
                                Color.blue,
                                style: StrokeStyle(lineWidth: 15, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .animation(.easeInOut(duration: 0.4), value: progress)
                        // Center label
                        VStack(spacing: 2) {
                            Text("\(displayCalories)")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                                .contentTransition(.numericText())
                                .animation(.easeInOut(duration: 0.22), value: displayCalories)
                            Text(showConsumed ? "eaten" : "left")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                                .animation(.none, value: showConsumed)
                        }
                    }
                    .frame(width: 128, height: 128)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)

                // Right side stats
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(showConsumed ? "Calories Eaten" : "Calories Left")
                            .font(.system(size: 15, weight: .semibold))
                            .animation(.none, value: showConsumed)
                        Text("Goal: \(goal) kcal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    HStack(spacing: 18) {
                        MiniStatView(label: "Eaten", value: "\(consumed)")
                        MiniStatView(label: "Left", value: "\(remaining)")
                    }

                    Text(motivationalText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(2)
                }

                Spacer(minLength: 0)
            }
            .padding(20)
        }
    }

    private var motivationalText: String {
        if remaining == 0 { return "Goal reached. Nice work 🎉🏆" }
        if progress < 0.33 { return "Great start. Keep going 🌱💪" }
        if progress < 0.75 { return "On track today 📈👍" }
        return "Almost there. Finish strong 🚀🔥"
    }
}

private struct MiniStatView: View {
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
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
            MacroCardView(
                name: "Protein",
                icon: "🥩",
                consumed: Int(appState.log.totalProtein),
                goal: proteinGoal,
                accent: proteinColor,
                showConsumed: showConsumed
            )
            MacroCardView(
                name: "Carbs",
                icon: "🍞",
                consumed: Int(appState.log.totalCarbs),
                goal: carbsGoal,
                accent: carbsColor,
                showConsumed: showConsumed
            )
            MacroCardView(
                name: "Fat",
                icon: "🥑",
                consumed: Int(appState.log.totalFats),
                goal: fatsGoal,
                accent: fatsColor,
                showConsumed: showConsumed
            )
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

    private var displayValue: Int { showConsumed ? consumed : max(goal - consumed, 0) }
    private var progress: Double { min(Double(consumed) / Double(goal), 1) }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 3)

            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(accent.opacity(0.13), lineWidth: 5)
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

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Quick Log")
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 2)

            // TabView (.page) provides native horizontal swipe with dot indicators.
            // Horizontal swipe does not conflict with the parent vertical ScrollView.
            TabView {
                WaterCardView(glasses: $waterGlasses)
                    .padding(.bottom, 18)   // room for page dots
                ComingSoonCardView()
                    .padding(.bottom, 18)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 104)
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

private struct WaterCardView: View {
    @Binding var glasses: Int
    private let glassGoal = 8

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 3)

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color(red: 0.25, green: 0.52, blue: 0.90).opacity(0.10))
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
                            Capsule().fill(Color.gray.opacity(0.1))
                            Capsule()
                                .fill(Color(red: 0.25, green: 0.52, blue: 0.90).opacity(0.65))
                                .frame(width: geo.size.width * min(Double(glasses) / Double(glassGoal), 1))
                                .animation(.spring(), value: glasses)
                        }
                    }
                    .frame(height: 4)
                }

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        if glasses > 0 { withAnimation(.spring()) { glasses -= 1 } }
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(glasses > 0
                                ? Color(red: 0.25, green: 0.52, blue: 0.90).opacity(0.55)
                                : Color.gray.opacity(0.2))
                    }
                    .buttonStyle(.plain)

                    Button {
                        if glasses < 20 { withAnimation(.spring()) { glasses += 1 } }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.90))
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
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 3)

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.07))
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
                    }
                }
            }
        }
    }
}

private struct EmptyLogView: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.04), radius: 8, y: 2)

            VStack(spacing: 8) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.secondary.opacity(0.35))
                Text("No food logged yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("Tap ➕ to add your first item")
                    .font(.caption)
                    .foregroundStyle(Color.secondary.opacity(0.6))
            }
            .padding(28)
        }
    }
}

private struct LoggedItemRowView: View {
    let item: FoodItem
    let onDelete: () -> Void

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.04), radius: 6, y: 2)

            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.blue.opacity(0.07))
                        .frame(width: 38, height: 38)
                    Text("🍴")
                        .font(.system(size: 22))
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
                        .foregroundStyle(Color.red.opacity(0.45))
                        .padding(8)
                        .background(Color.red.opacity(0.06))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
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
