import SwiftUI

// MARK: - Shared Subpage Components
//
// Defined here as module-internal (no `private`) so all Settings
// subpages can reuse them without an extra file.

struct SubpageHeaderView: View {
    let title: String
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Settings")
                        .font(.system(size: 16, weight: .medium))
                }
                .foregroundStyle(.blue)
            }
            .buttonStyle(.plain)

            Spacer()

            Text(title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()

            // Mirror of back button to optically center the title
            HStack(spacing: 5) {
                Image(systemName: "chevron.left").font(.system(size: 15))
                Text("Settings").font(.system(size: 16))
            }
            .opacity(0)
        }
    }
}

struct SubpageCardSurface: View {
    @Environment(\.colorScheme) private var cs
    var cornerRadius: CGFloat = 20

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(cs == .dark ? Color(white: 0.14) : Color.white)
            .shadow(
                color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.06),
                radius: cs == .dark ? 10 : 12,
                y: cs == .dark ? 3 : 4
            )
    }
}

// MARK: - GoalsSettingsView

struct GoalsSettingsView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @State private var goalText = ""
    @State private var showSavedBadge = false
    @FocusState private var goalFieldFocused: Bool

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    var body: some View {
        VStack(spacing: 0) {
            SubpageHeaderView(title: "Nutrition Goals") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    calorieGoalCard
                    macroBreakdownCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 36)
            }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { goalText = "\(appState.goals.dailyCalorieGoal)" }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { goalFieldFocused = false }
            }
        }
    }

    // MARK: - Calorie Goal Card

    private var calorieGoalCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.orange.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Image(systemName: "target")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.orange)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Daily Calories")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Set your calorie target")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if showSavedBadge {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                                .font(.system(size: 13))
                            Text("Saved")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.green)
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }

                Divider().opacity(0.4)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    TextField("2000", text: $goalText)
                        .keyboardType(.numberPad)
                        .focused($goalFieldFocused)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: 130)

                    Text("kcal")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)

                    Spacer()
                }

                Button(action: saveGoal) {
                    Text("Save Goal")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(
                            canSave
                                ? Color.blue
                                : Color.secondary.opacity(0.25)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                        .animation(.easeInOut(duration: 0.18), value: canSave)
                }
                .disabled(!canSave)
                .buttonStyle(.plain)
            }
            .padding(18)
        }
    }

    // MARK: - Macro Breakdown Card

    private var macroBreakdownCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.green.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Image(systemName: "chart.pie.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.green)
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Macro Targets")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Derived from your calorie goal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider().opacity(0.4)

                VStack(spacing: 0) {
                    macroRow(
                        emoji: "🥩", name: "Protein",
                        value: proteinGoal, unit: "g",
                        color: Color(red: 0.88, green: 0.27, blue: 0.27)
                    )
                    Divider().padding(.leading, 38).opacity(0.30)
                    macroRow(
                        emoji: "🍞", name: "Carbs",
                        value: carbsGoal, unit: "g",
                        color: Color(red: 0.94, green: 0.55, blue: 0.15)
                    )
                    Divider().padding(.leading, 38).opacity(0.30)
                    macroRow(
                        emoji: "🥑", name: "Fat",
                        value: fatsGoal, unit: "g",
                        color: Color(red: 0.25, green: 0.52, blue: 0.90)
                    )
                }

                Text("Split: 30% protein · 45% carbs · 25% fat")
                    .font(.caption2)
                    .foregroundStyle(Color.secondary.opacity(0.65))
                    .padding(.top, 2)
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private func macroRow(emoji: String, name: String, value: Int, unit: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Text(emoji)
                .font(.system(size: 19))
                .frame(width: 26)

            Text(name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            Text("\(value)\(unit)")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
        }
        .padding(.vertical, 10)
    }

    // MARK: - Logic

    private var canSave: Bool {
        guard let v = Int(goalText) else { return false }
        return v > 0 && v <= 10_000
    }

    private var cal: Int { appState.goals.dailyCalorieGoal }
    private var proteinGoal: Int { max(Int(Double(cal) * 0.30 / 4), 1) }
    private var carbsGoal:   Int { max(Int(Double(cal) * 0.45 / 4), 1) }
    private var fatsGoal:    Int { max(Int(Double(cal) * 0.25 / 9), 1) }

    private func saveGoal() {
        guard let v = Int(goalText) else { return }
        appState.goals.dailyCalorieGoal = v

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            showSavedBadge = true
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.25)) {
                showSavedBadge = false
            }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        GoalsSettingsView()
    }
    .environmentObject(AppState())
}
