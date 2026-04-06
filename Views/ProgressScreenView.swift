import SwiftUI

// MARK: - ProgressScreenView
// Named ProgressScreenView to avoid shadowing SwiftUI.ProgressView.

struct ProgressScreenView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @State private var analytics: ProgressAnalytics = .empty

    var body: some View {
        VStack(spacing: 0) {
            ProgressPageHeaderView()
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    ConsistencyCardView(analytics: analytics)
                    CombinedTrendsCardView(analytics: analytics, goal: appState.goals.dailyCalorieGoal)
                    WellnessCarouselSection()
                    RecentDaysSection(analytics: analytics, goal: appState.goals.dailyCalorieGoal)
                }
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 32)
            }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { reloadAnalytics() }
        .onChange(of: appState.log.items.count) { _, _ in reloadAnalytics() }
        .onChange(of: appState.goals.dailyCalorieGoal) { _, _ in reloadAnalytics() }
    }

    // Deep charcoal in dark — not pitch black. Premium layered feel.
    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private func reloadAnalytics() {
        analytics = ProgressAnalyticsService.compute(goal: appState.goals.dailyCalorieGoal)
    }
}

// MARK: - Page Header

private struct ProgressPageHeaderView: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "chart.bar.fill")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(.tertiary)

            Text("Progress")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()

            Text("Last 7 days")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Adaptive Card Surface
//
// In light mode: white card with soft shadow.
// In dark mode: elevated charcoal (#242428) — not near-black — with deeper shadow.
// Cards feel layered and premium on both appearances.

private struct CardSurface: View {
    @Environment(\.colorScheme) private var cs
    let cornerRadius: CGFloat

    init(_ cornerRadius: CGFloat = 22) {
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(cs == .dark ? Color(white: 0.14) : Color.white)
            .shadow(
                color: cs == .dark ? .black.opacity(0.45) : .black.opacity(0.07),
                radius: cs == .dark ? 10 : 14,
                y: cs == .dark ? 3 : 5
            )
    }
}

// MARK: - Shared Small Components

private struct SectionLabel: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .padding(.horizontal, 2)
    }
}

private struct MacroTagView: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(color.opacity(0.8))
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(color.opacity(0.10))
        .clipShape(Capsule())
    }
}

// MARK: - Consistency Card

private struct ConsistencyCardView: View {
    let analytics: ProgressAnalytics

    private var accentColor: Color {
        if analytics.consistencyPercent >= 80 { return .green }
        if analytics.consistencyPercent >= 50 { return Color(red: 0.94, green: 0.55, blue: 0.15) }
        return Color(red: 0.88, green: 0.27, blue: 0.27)
    }

    private var badgeEmoji: String {
        if analytics.currentStreak >= 5 { return "🔥" }
        if analytics.consistencyPercent >= 70 { return "💪" }
        if analytics.consistencyPercent >= 40 { return "📈" }
        return "🌱"
    }

    private var message: String {
        if analytics.consistencyPercent >= 80 { return "Great consistency! Keep it up." }
        if analytics.consistencyPercent >= 50 { return "Good effort. Try to log every day." }
        if analytics.consistencyPercent > 0   { return "Getting started — every day counts." }
        return "No data logged this week yet."
    }

    var body: some View {
        ZStack {
            CardSurface()
            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Consistency")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Text("Logging habits this week")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(badgeEmoji)
                        .font(.system(size: 26))
                }

                Divider().opacity(0.55)

                // Three stats separated by vertical rules
                HStack(spacing: 0) {
                    ConsistencyStatPill(
                        icon: "🔥",
                        value: analytics.currentStreak == 0 ? "—" : "\(analytics.currentStreak)",
                        label: "Streak"
                    )
                    Rectangle().fill(Color.secondary.opacity(0.18)).frame(width: 1, height: 38)
                    ConsistencyStatPill(
                        icon: "📅",
                        value: "\(analytics.daysWithData)/7",
                        label: "Logged"
                    )
                    Rectangle().fill(Color.secondary.opacity(0.18)).frame(width: 1, height: 38)
                    ConsistencyStatPill(
                        icon: "✅",
                        value: "\(analytics.consistencyPercent)%",
                        label: "Rate"
                    )
                }

                // Slim progress bar + message
                VStack(alignment: .leading, spacing: 5) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.secondary.opacity(0.1))
                            Capsule()
                                .fill(accentColor.opacity(0.7))
                                .frame(width: geo.size.width * CGFloat(analytics.consistencyPercent) / 100)
                                .animation(.spring(response: 0.55, dampingFraction: 0.75), value: analytics.consistencyPercent)
                        }
                    }
                    .frame(height: 5)
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(18)
        }
    }
}

private struct ConsistencyStatPill: View {
    let icon: String
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 3) {
            Text(icon).font(.system(size: 16))
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
            Text(label)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Combined Trends Card (Calories / Macros)

private struct CombinedTrendsCardView: View {
    let analytics: ProgressAnalytics
    let goal: Int

    @State private var activeTab = 0

    var body: some View {
        ZStack {
            CardSurface()
            VStack(alignment: .leading, spacing: 14) {
                // Header: title + pill tab toggle
                HStack {
                    Text("Trends")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                    Spacer()
                    TrendsPillToggle(activeTab: $activeTab)
                }

                Divider().opacity(0.55)

                // Content area: ZStack keeps height stable during tab switch
                ZStack(alignment: .topLeading) {
                    CalorieTrendContent(analytics: analytics, goal: goal)
                        .opacity(activeTab == 0 ? 1 : 0)
                    MacroTrendsContent(analytics: analytics)
                        .opacity(activeTab == 1 ? 1 : 0)
                }
                .animation(.easeInOut(duration: 0.2), value: activeTab)
            }
            .padding(18)
        }
    }
}

// Segmented pill toggle for the trends card
private struct TrendsPillToggle: View {
    @Binding var activeTab: Int
    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 0) {
            pillButton("Calories", tag: 0)
            pillButton("Macros",   tag: 1)
        }
        .background(Color.secondary.opacity(cs == .dark ? 0.14 : 0.08))
        .clipShape(Capsule())
    }

    @ViewBuilder
    private func pillButton(_ title: String, tag: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.18)) { activeTab = tag }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: activeTab == tag ? .semibold : .regular))
                .foregroundStyle(activeTab == tag ? .primary : .secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    activeTab == tag
                        ? Color(uiColor: .systemBackground).opacity(0.85)
                        : Color.clear
                )
                .clipShape(Capsule())
                .padding(2)
        }
        .buttonStyle(.plain)
    }
}

// Calorie bars content (tab 0)
private struct CalorieTrendContent: View {
    let analytics: ProgressAnalytics
    let goal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Avg stat line
            if analytics.avgDailyCalories > 0 {
                HStack(spacing: 5) {
                    Text("\(analytics.avgDailyCalories) kcal")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    Text("avg / day")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(Color.secondary.opacity(0.4))
                    Text("Goal: \(goal)")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }

            CalorieBarsView(days: analytics.days, goal: goal)

            // Compact legend
            HStack(spacing: 12) {
                LegendDot(color: Color.blue.opacity(0.42), label: "Under goal")
                LegendDot(color: Color.green.opacity(0.65), label: "At/over goal")
                Spacer()
                HStack(spacing: 4) {
                    Rectangle()
                        .fill(Color.blue.opacity(0.4))
                        .frame(width: 12, height: 1.5)
                    Text("Goal line")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// Macro trends content (tab 1)
private struct MacroTrendsContent: View {
    let analytics: ProgressAnalytics

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        VStack(spacing: 12) {
            MacroTrendRowView(
                name: "Protein", emoji: "🥩",
                values: analytics.days.map { $0.totalProtein },
                color: proteinColor
            )
            MacroTrendRowView(
                name: "Carbs", emoji: "🍞",
                values: analytics.days.map { $0.totalCarbs },
                color: carbsColor
            )
            MacroTrendRowView(
                name: "Fat", emoji: "🥑",
                values: analytics.days.map { $0.totalFats },
                color: fatsColor
            )
        }
    }
}

// MARK: - Calorie Bar Chart

private struct CalorieBarsView: View {
    let days: [DaySummary]
    let goal: Int

    private let barAreaHeight: CGFloat = 88

    private static let dayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f
    }()

    private var maxValue: Int {
        let peak = days.map { $0.totalCalories }.max() ?? 0
        return max(peak, goal) + max(Int(Double(goal) * 0.18), 120)
    }

    private func barH(_ day: DaySummary) -> CGFloat {
        guard !day.isEmpty, maxValue > 0 else { return 0 }
        return max(CGFloat(day.totalCalories) / CGFloat(maxValue) * barAreaHeight, 4)
    }

    private func barColor(_ day: DaySummary) -> Color {
        if day.totalCalories >= goal { return .green.opacity(0.65) }
        if Calendar.current.isDateInToday(day.date) { return .blue }
        return Color.blue.opacity(0.38)
    }

    var body: some View {
        VStack(spacing: 4) {
            // Calorie value labels
            HStack(spacing: 5) {
                ForEach(days, id: \.dateString) { day in
                    Group {
                        if !day.isEmpty {
                            Text("\(day.totalCalories)")
                                .font(.system(size: 7, weight: .medium))
                                .foregroundStyle(.secondary)
                                .minimumScaleFactor(0.6)
                        } else {
                            Text("—")
                                .font(.system(size: 7))
                                .foregroundStyle(Color.secondary.opacity(0.3))
                        }
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                }
            }

            // Bars + goal dashed line overlay
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(days, id: \.dateString) { day in
                    let h = barH(day)
                    Group {
                        if h > 0 {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(barColor(day))
                                .frame(height: h)
                        } else {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.gray.opacity(0.13))
                                .frame(height: 3)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: barAreaHeight)
            .overlay {
                GeometryReader { geo in
                    let lineY = geo.size.height * (1 - CGFloat(goal) / CGFloat(maxValue))
                    Path { p in
                        p.move(to: .init(x: 0, y: lineY))
                        p.addLine(to: .init(x: geo.size.width, y: lineY))
                    }
                    .stroke(Color.blue.opacity(0.4), style: .init(lineWidth: 1.5, dash: [5, 3]))
                }
            }

            // Day name labels
            HStack(spacing: 5) {
                ForEach(days, id: \.dateString) { day in
                    let isToday = Calendar.current.isDateInToday(day.date)
                    Text(Self.dayFmt.string(from: day.date))
                        .font(.system(size: 9, weight: isToday ? .bold : .regular))
                        .foregroundStyle(isToday ? Color.blue : Color.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }
}

private struct LegendDot: View {
    let color: Color
    let label: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).font(.system(size: 10)).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Macro Sparkline Row

private struct MacroTrendRowView: View {
    let name: String
    let emoji: String
    let values: [Double]
    let color: Color

    @Environment(\.colorScheme) private var cs

    private let barH: CGFloat = 28

    private var maxVal: Double { max(values.max() ?? 1, 1) }
    private var avgVal: Double {
        let active = values.filter { $0 > 0 }
        return active.isEmpty ? 0 : active.reduce(0, +) / Double(active.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                HStack(spacing: 5) {
                    Text(emoji).font(.system(size: 12))
                    Text(name).font(.system(size: 12, weight: .semibold))
                }
                Spacer()
                Text(avgVal > 0 ? "avg \(Int(avgVal))g" : "—")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 4) {
                ForEach(0..<values.count, id: \.self) { i in
                    let v = values[i]
                    let frac = v > 0 ? CGFloat(v) / CGFloat(maxVal) : 0
                    let h: CGFloat = v > 0 ? max(frac * barH, 4) : 3
                    // Slightly higher base opacity in dark mode for better visibility
                    let opacity: Double = v > 0
                        ? (cs == .dark ? 0.6 + Double(frac) * 0.30 : 0.40 + Double(frac) * 0.50)
                        : 0.0
                    RoundedRectangle(cornerRadius: 3)
                        .fill(v > 0 ? color.opacity(opacity) : Color.secondary.opacity(0.1))
                        .frame(height: h)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: barH)
        }
    }
}

// MARK: - Wellness Carousel
//
// Reserved section for future wellness/body metrics features.
// Currently shows intentional placeholder cards — designed but not yet wired up.

private struct WellnessCarouselSection: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Wellness")

            TabView {
                WellnessPlaceholderCard(
                    icon: "scalemass.fill",
                    iconColor: Color(red: 0.55, green: 0.33, blue: 0.82),
                    title: "Weight",
                    subtitle: "Log your weight trend"
                )
                .padding(.bottom, 18)

                WellnessPlaceholderCard(
                    icon: "figure.walk",
                    iconColor: Color(red: 0.20, green: 0.68, blue: 0.62),
                    title: "Activity",
                    subtitle: "Steps & movement"
                )
                .padding(.bottom, 18)

                WellnessPlaceholderCard(
                    icon: "moon.stars.fill",
                    iconColor: Color(red: 0.32, green: 0.48, blue: 0.88),
                    title: "Mindfulness",
                    subtitle: "Meditation & rest"
                )
                .padding(.bottom, 18)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 96)
        }
    }
}

private struct WellnessPlaceholderCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String

    @Environment(\.colorScheme) private var cs

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(cs == .dark ? Color(white: 0.14) : Color.white)
                .shadow(
                    color: cs == .dark ? .black.opacity(0.45) : .black.opacity(0.05),
                    radius: 8, y: 3
                )

            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(iconColor.opacity(cs == .dark ? 0.18 : 0.10))
                        .frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 19, weight: .medium))
                        .foregroundStyle(iconColor.opacity(cs == .dark ? 0.80 : 0.72))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("Soon")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(iconColor.opacity(0.75))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(iconColor.opacity(cs == .dark ? 0.16 : 0.08))
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - Recent Days (Grouped Card)
//
// All 7 days live inside one grouped card with internal dividers.
// This is far more compact and premium than 7 individual shadow cards.

private struct RecentDaysSection: View {
    let analytics: ProgressAnalytics
    let goal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title: "Recent")

            ZStack {
                CardSurface(20)
                VStack(spacing: 0) {
                    let days = Array(analytics.days.reversed()) // newest first
                    ForEach(Array(days.enumerated()), id: \.element.dateString) { idx, day in
                        CompactDayRowView(day: day, goal: goal)
                        if idx < days.count - 1 {
                            // Inset divider — aligned with text start (after status circle)
                            Divider()
                                .opacity(0.45)
                                .padding(.leading, 14 + 34 + 12)
                        }
                    }
                }
            }
        }
    }
}

private struct CompactDayRowView: View {
    let day: DaySummary
    let goal: Int

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(day.totalCalories) / Double(goal), 1.0)
    }

    private var isToday: Bool { Calendar.current.isDateInToday(day.date) }

    private var dayTitle: String {
        if isToday { return "Today" }
        if Calendar.current.isDateInYesterday(day.date) { return "Yesterday" }
        return Self.weekdayFmt.string(from: day.date)
    }

    private static let weekdayFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "EEE"; return f
    }()
    private static let dateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    var body: some View {
        HStack(spacing: 12) {
            // Status ring circle
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.10))
                    .frame(width: 34, height: 34)
                Image(systemName: statusIcon)
                    .font(.system(size: statusIconSize, weight: .semibold))
                    .foregroundStyle(statusColor)
            }

            // Day name + date
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(dayTitle)
                        .font(.system(size: 13, weight: isToday ? .bold : .semibold))
                        .foregroundStyle(isToday ? Color.blue : .primary)
                    if isToday {
                        Text("now")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Color.blue.opacity(0.65))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.blue.opacity(0.09))
                            .clipShape(Capsule())
                    }
                }
                Text(Self.dateFmt.string(from: day.date))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Right: calories + macro pills
            if day.isEmpty {
                Text("No data")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.secondary.opacity(0.45))
            } else {
                VStack(alignment: .trailing, spacing: 3) {
                    Text("\(day.totalCalories) kcal")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(progress >= 1 ? Color.green : .primary)

                    if day.totalProtein > 0 || day.totalCarbs > 0 || day.totalFats > 0 {
                        HStack(spacing: 3) {
                            if day.totalProtein > 0 {
                                MacroTagView(value: Int(day.totalProtein), label: "P", color: proteinColor)
                            }
                            if day.totalCarbs > 0 {
                                MacroTagView(value: Int(day.totalCarbs), label: "C", color: carbsColor)
                            }
                            if day.totalFats > 0 {
                                MacroTagView(value: Int(day.totalFats), label: "F", color: fatsColor)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
    }

    private var statusColor: Color {
        if day.isEmpty { return .secondary }
        if progress >= 1 { return .green }
        return .blue
    }

    private var statusIcon: String {
        if day.isEmpty { return "minus" }
        if progress >= 1 { return "checkmark" }
        return "circle.fill"
    }

    private var statusIconSize: CGFloat {
        day.isEmpty ? 10 : (progress >= 1 ? 12 : 7)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ProgressScreenView()
    }
    .environmentObject(AppState())
}
