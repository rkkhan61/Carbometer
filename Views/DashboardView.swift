import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            dateStrip
                .padding(.horizontal)
                .padding(.vertical, 4)

            ScrollView {
                VStack(spacing: 16) {
                    heroProgressCard
                    summaryCards
                    Spacer(minLength: 10)
                }
                .padding()
            }
        }
        .navigationTitle("Dashboard")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Hero Card

    private var heroProgressCard: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.blue.opacity(0.95),
                    Color.blue.opacity(0.55),
                    Color.blue.opacity(0.30)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // subtle shine
            Circle()
                .fill(Color.white.opacity(0.18))
                .frame(width: 260, height: 260)
                .blur(radius: 12)
                .offset(x: 140, y: -140)

            HStack(spacing: 18) {
                ZStack {
                    // Soft glow "halo" behind the ring (Apple Fitness vibe)
                    Circle()
                        .stroke(Color.white.opacity(0.10), lineWidth: 26)
                        .blur(radius: 10)

                    // Background ring
                    Circle()
                        .stroke(Color.white.opacity(0.22), lineWidth: 16)

                    // Progress glow layer (slightly thicker + blurred)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.white.opacity(0.55),
                            style: StrokeStyle(lineWidth: 22, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .blur(radius: 6)
                        .animation(.easeInOut(duration: 0.35), value: progress)

                    // Main progress ring
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.white,
                            style: StrokeStyle(lineWidth: 16, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.35), value: progress)

                    VStack(spacing: 4) {
                        Text("\(caloriesRemaining)")
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .animation(.easeInOut(duration: 0.25), value: caloriesRemaining)

                        Text("remaining")
                            .font(.subheadline)
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                }
                .frame(width: 150, height: 150)

                VStack(alignment: .leading, spacing: 10) {
                    Text(selectedDateLabel)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.85))

                    Text("\(appState.log.totalCalories) / \(appState.goals.dailyCalorieGoal) kcal")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .animation(.easeInOut(duration: 0.25), value: appState.log.totalCalories)

                    Text(motivationalText)
                        .font(.subheadline)
                        .foregroundStyle(Color.white.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                        .animation(.easeInOut(duration: 0.3), value: motivationalText)

                    Spacer(minLength: 0)
                }

                Spacer()
            }
            .padding(18)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(radius: 10, y: 6)
    }

    // MARK: - Summary Cards

    private var summaryCards: some View {
        VStack(spacing: 12) {
            infoCard(title: "Goal", value: "\(appState.goals.dailyCalorieGoal) kcal", systemImage: "target")
            infoCard(title: "Consumed", value: "\(appState.log.totalCalories) kcal", systemImage: "flame.fill")

            // NEW: macros
            infoCard(title: "Protein 💪", value: "\(Int(appState.log.totalProtein)) g", systemImage: "bolt.fill")
            infoCard(title: "Carbs 🍞", value: "\(Int(appState.log.totalCarbs)) g", systemImage: "leaf.fill")
            infoCard(title: "Fats 🥑", value: "\(Int(appState.log.totalFats)) g", systemImage: "drop.fill")
        }
    }

    private func infoCard(title: String, value: String, systemImage: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.blue)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }

            Spacer()
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: - Date Strip

    /// Minimal functional date strip — 7 tappable day buttons, no heavy styling.
    /// Tapping any day sets appState.selectedDate which loads that day's log.
    private var dateStrip: some View {
        HStack(spacing: 0) {
            ForEach(WeeklyLogService.last7Days(), id: \.dateString) { day in
                Button {
                    appState.selectedDate = Calendar.current.startOfDay(for: day.date)
                } label: {
                    VStack(spacing: 2) {
                        Text(Self.weekdayFormatter.string(from: day.date))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(Self.dayNumberFormatter.string(from: day.date))
                            .font(.caption)
                            .fontWeight(isSelectedDay(day.date) ? .bold : .regular)
                            .foregroundStyle(isSelectedDay(day.date) ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(isSelectedDay(day.date) ? Color.accentColor.opacity(0.15) : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                   .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func isSelectedDay(_ date: Date) -> Bool {
        Calendar.current.isDate(date, inSameDayAs: appState.selectedDate)
    }

    private static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f
    }()

    private static let dayNumberFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "d"
        return f
    }()

    private static let displayDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMM d"
        return f
    }()

    // MARK: - Computed

    private var selectedDateLabel: String {
        Calendar.current.isDateInToday(appState.selectedDate)
            ? "Today"
            : Self.displayDateFormatter.string(from: appState.selectedDate)
    }

    private var caloriesRemaining: Int {
        max(appState.goals.dailyCalorieGoal - appState.log.totalCalories, 0)
    }

    private var progress: Double {
        let goal = appState.goals.dailyCalorieGoal
        guard goal > 0 else { return 0 }
        let ratio = Double(appState.log.totalCalories) / Double(goal)
        return min(max(ratio, 0), 1)
    }

    private var motivationalText: String {
        if caloriesRemaining == 0 {
            return "🎉 Goal reached — nice work."
        } else if progress < 0.33 {
            return "🚀 Great start. Keep going."
        } else if progress < 0.75 {
            return "🔥 You’re on track today."
        } else {
            return "💪 Almost there — finish strong."
        }
    }
}

#Preview {
    ContentView()
}
