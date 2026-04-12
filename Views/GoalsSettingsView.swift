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

            // Mirror of back button — keeps title optically centred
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

    // Calorie goal
    @State private var goalText = ""
    @State private var showCalorieSavedBadge = false

    // Macro goals
    @State private var useManualMacros = false
    @State private var proteinText = ""
    @State private var carbsText   = ""
    @State private var fatText     = ""
    @State private var showMacroSavedBadge = false

    @FocusState private var focusedField: GoalsField?
    private enum GoalsField { case calories, protein, carbs, fat }

    private var pageBackground: Color { Color.appGroupedBackground(colorScheme) }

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
                    macroTargetsCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { loadFromStore() }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
    }

    // MARK: - Calorie Goal Card

    private var calorieGoalCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    iconBadge("target", color: .orange)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Daily Calories")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Set your calorie target")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    savedBadge(show: showCalorieSavedBadge)
                }

                Divider().opacity(0.4)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    TextField("2000", text: $goalText)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .calories)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: 130)

                    Text("kcal")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 6)

                    Spacer()
                }

                saveButton(label: "Save Goal", enabled: canSaveCalories) {
                    saveCalorieGoal()
                }

                if let v = Int(goalText), (v < 500 || v > 6_000) {
                    Text("Enter a value between 500 and 6,000 kcal.")
                        .font(.caption2)
                        .foregroundStyle(Color.red.opacity(0.65))
                }
            }
            .padding(18)
        }
    }

    // MARK: - Macro Targets Card

    private var macroTargetsCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                // Card header
                HStack(spacing: 10) {
                    iconBadge("chart.pie.fill", color: .green)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Macro Targets")
                            .font(.system(size: 15, weight: .semibold))
                        Text(useManualMacros ? "Custom goals" : "Derived from calorie goal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    savedBadge(show: showMacroSavedBadge)
                }

                Divider().opacity(0.4)

                // Mode toggle
                Picker("Mode", selection: $useManualMacros) {
                    Text("Auto").tag(false)
                    Text("Manual").tag(true)
                }
                .pickerStyle(.segmented)
                .onChange(of: useManualMacros) { _, manual in
                    if !manual {
                        // Switching to Auto — reset fields to derived values; sink persists the change
                        appState.goals.useManualMacros = false
                        syncManualFieldsToDerived()
                    } else {
                        // Switching to Manual — restore previously saved manual values (or derived as placeholder)
                        let g = appState.goals
                        proteinText = g.proteinGoal > 0 ? "\(g.proteinGoal)" : "\(g.derivedProteinGoal)"
                        carbsText   = g.carbsGoal   > 0 ? "\(g.carbsGoal)"   : "\(g.derivedCarbsGoal)"
                        fatText     = g.fatGoal     > 0 ? "\(g.fatGoal)"     : "\(g.derivedFatGoal)"
                    }
                }

                // Macro rows
                VStack(spacing: 0) {
                    macroRow(emoji: "🥩", name: "Protein", field: .protein,
                             text: $proteinText,
                             color: .macroProtein)
                    Divider().padding(.leading, 38).opacity(0.28)
                    macroRow(emoji: "🍞", name: "Carbs", field: .carbs,
                             text: $carbsText,
                             color: .macroCarbs)
                    Divider().padding(.leading, 38).opacity(0.28)
                    macroRow(emoji: "🥑", name: "Fat", field: .fat,
                             text: $fatText,
                             color: .macroFats)
                }

                // Save button — only visible in Manual mode
                if useManualMacros {
                    saveButton(label: "Save Macros", enabled: canSaveMacros) {
                        saveMacroGoals()
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    Text("Split: 30% protein · 45% carbs · 25% fat")
                        .font(.caption2)
                        .foregroundStyle(Color.secondary.opacity(0.60))
                }
            }
            .padding(18)
            .animation(.easeInOut(duration: 0.2), value: useManualMacros)
        }
    }

    @ViewBuilder
    private func macroRow(
        emoji: String,
        name: String,
        field: GoalsField,
        text: Binding<String>,
        color: Color
    ) -> some View {
        HStack(spacing: 10) {
            Text(emoji)
                .font(.system(size: 19))
                .frame(width: 26)

            Text(name)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            if useManualMacros {
                HStack(spacing: 4) {
                    TextField("0", text: text)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: field)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(color)
                        .frame(width: 52)

                    Text("g")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .frame(width: 14, alignment: .leading)
                }
            } else {
                Text("\(Int(text.wrappedValue) ?? 0)g")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(color)
            }
        }
        .padding(.vertical, 10)
    }

    // MARK: - Shared Subviews

    @ViewBuilder
    private func iconBadge(_ systemName: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(color.opacity(0.12))
                .frame(width: 36, height: 36)
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    private func savedBadge(show: Bool) -> some View {
        if show {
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

    @ViewBuilder
    private func saveButton(label: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(enabled ? Color.blue : Color.secondary.opacity(0.25))
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .animation(.easeInOut(duration: 0.18), value: enabled)
        }
        .disabled(!enabled)
        .buttonStyle(.plain)
    }

    // MARK: - Logic

    private var canSaveCalories: Bool {
        guard let v = Int(goalText) else { return false }
        return v >= 500 && v <= 6_000
    }

    private var canSaveMacros: Bool {
        guard let p = Int(proteinText), let c = Int(carbsText), let f = Int(fatText) else { return false }
        return p >= 0 && c >= 0 && f >= 0
    }

    private func loadFromStore() {
        let g = appState.goals
        goalText = "\(g.dailyCalorieGoal)"
        useManualMacros = g.useManualMacros
        if g.useManualMacros {
            proteinText = g.proteinGoal > 0 ? "\(g.proteinGoal)" : "\(g.derivedProteinGoal)"
            carbsText   = g.carbsGoal   > 0 ? "\(g.carbsGoal)"   : "\(g.derivedCarbsGoal)"
            fatText     = g.fatGoal     > 0 ? "\(g.fatGoal)"     : "\(g.derivedFatGoal)"
        } else {
            syncManualFieldsToDerived()
        }
    }

    private func syncManualFieldsToDerived() {
        let g = appState.goals
        proteinText = "\(g.derivedProteinGoal)"
        carbsText   = "\(g.derivedCarbsGoal)"
        fatText     = "\(g.derivedFatGoal)"
    }

    private func saveCalorieGoal() {
        guard let v = Int(goalText) else { return }
        appState.goals.dailyCalorieGoal = v

        // If in auto mode, refresh derived macro display
        if !useManualMacros {
            syncManualFieldsToDerived()
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            showCalorieSavedBadge = true
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.25)) { showCalorieSavedBadge = false }
        }
    }

    private func saveMacroGoals() {
        guard let p = Int(proteinText), let c = Int(carbsText), let f = Int(fatText) else { return }
        // Write through appState.goals so the dashboard updates reactively;
        // AppState.$goals sink persists all values to UserSettingsStore automatically.
        appState.goals.proteinGoal     = p
        appState.goals.carbsGoal       = c
        appState.goals.fatGoal         = f
        appState.goals.useManualMacros = true

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            showMacroSavedBadge = true
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.25)) { showMacroSavedBadge = false }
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
