import SwiftUI

struct ProfileSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    // Unit system — persisted immediately on toggle
    @State private var unitSystem: UnitSystem = .metric

    // Height inputs (internal storage is always cm via LocalWeightStore)
    @State private var cmStr: String = "170"
    @State private var feetStr: String = "5"
    @State private var inchesStr: String = "7"

    // Weight inputs (internal storage is always kg via LocalWeightStore)
    @State private var weightKgStr: String = ""
    @State private var weightLbStr: String = ""

    // Other metrics
    @State private var ageStr: String = "25"
    @State private var selectedSex: Int = 0

    @State private var showSavedBadge = false
    @State private var recentWeightEntries: [WeightEntry] = []
    @State private var weightSaveFailed = false

    private static let historyDateFmt: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "MMM d"; return f
    }()

    @FocusState private var focusedField: ProfileField?
    private enum ProfileField { case cm, feet, inches, weightKg, weightLb, age }

    private var pageBackground: Color { Color.appGroupedBackground(colorScheme) }

    // MARK: - Validation

    private var canSave: Bool {
        // Height
        let heightOK: Bool
        if unitSystem == .metric {
            if let h = Double(cmStr) { heightOK = h >= 50 && h <= 280 } else { heightOK = false }
        } else {
            if let ft = Int(feetStr), let ins = Int(inchesStr) {
                let cm = Double(ft * 12 + ins) * 2.54
                heightOK = cm >= 50 && cm <= 280
            } else { heightOK = false }
        }

        // Weight (optional — allow empty to skip)
        let weightOK: Bool
        if unitSystem == .metric {
            if weightKgStr.isEmpty { weightOK = true }
            else if let w = Double(weightKgStr) { weightOK = w >= 20 && w <= 300 }
            else { weightOK = false }
        } else {
            if weightLbStr.isEmpty { weightOK = true }
            else if let w = Double(weightLbStr) { weightOK = w >= 44 && w <= 660 }
            else { weightOK = false }
        }

        // Age
        let ageOK = Int(ageStr).map { $0 > 0 && $0 < 130 } ?? false

        return heightOK && weightOK && ageOK
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            SubpageHeaderView(title: "Body Metrics") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    metricsInputCard
                    weightHistoryCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { loadFromStores() }
        .onChange(of: unitSystem) { _, newSystem in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            UserSettingsStore.shared.unitSystem = newSystem
            syncHeightDisplay(from: LocalWeightStore.shared.heightCm)
            syncWeightDisplay(from: LocalWeightStore.shared.latestEntry()?.kilograms)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
    }

    // MARK: - Metrics Input Card

    private var metricsInputCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                // Card header
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color(red: 0.25, green: 0.52, blue: 0.90).opacity(0.12))
                            .frame(width: 36, height: 36)
                        Text("⚖️")
                            .font(.system(size: 18))
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Your Measurements")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Saved locally on this device")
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

                // Unit system toggle
                HStack {
                    Text("Units")
                        .font(.system(size: 14, weight: .medium))

                    Spacer()

                    Picker("Units", selection: $unitSystem) {
                        Text("Metric").tag(UnitSystem.metric)
                        Text("Imperial").tag(UnitSystem.imperial)
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 172)
                }

                Divider().opacity(0.28)

                // Height — adapts to unit system
                heightRow

                Divider().opacity(0.28)

                // Weight — editable
                weightRow

                Divider().opacity(0.28)

                // Age
                metricRow(label: "Age", text: $ageStr, unit: "yrs",
                          keyboard: .numberPad, field: .age)

                Divider().opacity(0.28)

                // Sex
                HStack {
                    Text("Sex")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.primary)

                    Spacer()

                    Picker("Sex", selection: $selectedSex) {
                        Text("Male").tag(0)
                        Text("Female").tag(1)
                    }
                    .pickerStyle(.menu)
                    .font(.system(size: 14))
                }
                .padding(.vertical, 4)

                Divider().opacity(0.28)

                // Save button
                Button(action: saveMetrics) {
                    Text("Save Metrics")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(canSave ? Color(red: 0.25, green: 0.52, blue: 0.90) : Color.secondary.opacity(0.25))
                        .clipShape(RoundedRectangle(cornerRadius: 13))
                        .animation(.easeInOut(duration: 0.18), value: canSave)
                }
                .disabled(!canSave)
                .buttonStyle(.plain)

                if !canSave {
                    Text("Check height (50–280 cm), weight (20–300 kg), and age (1–129).")
                        .font(.caption2)
                        .foregroundStyle(Color.red.opacity(0.65))
                        .padding(.top, 2)
                }
            }
            .padding(18)
        }
    }

    // Height row adapts between metric (single cm field) and imperial (ft + in fields)
    @ViewBuilder
    private var heightRow: some View {
        HStack {
            Text("Height")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            if unitSystem == .metric {
                HStack(spacing: 4) {
                    TextField("170", text: $cmStr)
                        .keyboardType(.numberPad)
                        .focused($focusedField, equals: .cm)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(width: 52)

                    Text("cm")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            } else {
                HStack(spacing: 6) {
                    HStack(spacing: 3) {
                        TextField("5", text: $feetStr)
                            .keyboardType(.numberPad)
                            .focused($focusedField, equals: .feet)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .frame(width: 32)
                        Text("ft")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    HStack(spacing: 3) {
                        TextField("9", text: $inchesStr)
                            .keyboardType(.numberPad)
                            .focused($focusedField, equals: .inches)
                            .multilineTextAlignment(.trailing)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .frame(width: 28)
                        Text("in")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(.vertical, 8)
    }

    // Weight row — editable, unit-adaptive
    @ViewBuilder
    private var weightRow: some View {
        HStack {
            Text("Weight")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            if unitSystem == .metric {
                HStack(spacing: 4) {
                    TextField("70", text: $weightKgStr)
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .weightKg)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(width: 56)

                    Text("kg")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            } else {
                HStack(spacing: 4) {
                    TextField("154", text: $weightLbStr)
                        .keyboardType(.decimalPad)
                        .focused($focusedField, equals: .weightLb)
                        .multilineTextAlignment(.trailing)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(width: 56)

                    Text("lb")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }

    @ViewBuilder
    private func metricRow(
        label: String,
        text: Binding<String>,
        unit: String,
        keyboard: UIKeyboardType,
        field: ProfileField
    ) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            HStack(spacing: 4) {
                TextField("—", text: text)
                    .keyboardType(keyboard)
                    .focused($focusedField, equals: field)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .frame(width: 52)

                Text(unit)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, alignment: .leading)
            }
        }
        .padding(.vertical, 8)
    }

    // MARK: - Weight History Card

    private var weightHistoryCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.green.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Text("📊")
                            .font(.system(size: 18))
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Recent Weight")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Last 7 logged days")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }

                Divider().opacity(0.4)

                if recentWeightEntries.isEmpty {
                    Text("No entries yet. Save metrics above to start tracking.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(recentWeightEntries.enumerated()), id: \.element.id) { idx, entry in
                            weightEntryRow(entry)
                            if idx < recentWeightEntries.count - 1 {
                                Divider().padding(.leading, 10).opacity(0.28)
                            }
                        }
                    }
                }

                if weightSaveFailed {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.system(size: 12))
                        Text("Weight could not be saved. Check available storage.")
                            .font(.caption2)
                            .foregroundStyle(.red)
                    }
                }
            }
            .padding(18)
        }
    }

    private func weightEntryRow(_ entry: WeightEntry) -> some View {
        HStack(spacing: 10) {
            Text(weightEntryDateLabel(entry.date))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)
            Spacer()
            let display = unitSystem == .metric
                ? String(format: "%.1f kg", entry.kilograms)
                : String(format: "%.1f lb", entry.kilograms * 2.20462)
            Text(display)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.90))
        }
        .padding(.vertical, 10)
    }

    private func weightEntryDateLabel(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInYesterday(date) { return "Yesterday" }
        return Self.historyDateFmt.string(from: date)
    }

    // MARK: - Store I/O

    private func loadFromStores() {
        let ws = UserSettingsStore.shared
        let lw = LocalWeightStore.shared

        unitSystem  = ws.unitSystem
        ageStr      = "\(ws.age)"
        selectedSex = ws.sex

        syncHeightDisplay(from: lw.heightCm)
        syncWeightDisplay(from: lw.latestEntry()?.kilograms)
        recentWeightEntries = lw.last7().reversed()
    }

    private func syncHeightDisplay(from cm: Double) {
        cmStr = "\(Int(cm))"
        let totalIn = Int(cm / 2.54)
        feetStr   = "\(totalIn / 12)"
        inchesStr = "\(totalIn % 12)"
    }

    private func syncWeightDisplay(from kg: Double?) {
        // Default to 70 kg when no weight has been logged yet (fresh install or after reset).
        let effective = kg ?? 70.0
        weightKgStr = String(format: "%.1f", effective)
        weightLbStr = String(format: "%.1f", effective * 2.20462)
    }

    private func saveMetrics() {
        let ws = UserSettingsStore.shared
        let lw = LocalWeightStore.shared

        // Height (always stored in cm)
        if unitSystem == .metric {
            if let h = Double(cmStr), h >= 50, h <= 280 {
                lw.heightCm = h
            }
        } else {
            if let ft = Int(feetStr), let ins = Int(inchesStr), ft >= 0, ins >= 0 {
                let cm = Double(ft * 12 + ins) * 2.54
                if cm >= 50 { lw.heightCm = cm }
            }
        }

        // Weight (save new entry if provided and valid)
        var weightSaveOk = true
        if unitSystem == .metric {
            if let w = Double(weightKgStr), w >= 20, w <= 300 {
                weightSaveOk = lw.save(kilograms: w)
            }
        } else {
            if let w = Double(weightLbStr), w >= 44, w <= 660 {
                weightSaveOk = lw.save(kilograms: w / 2.20462)
            }
        }
        weightSaveFailed = !weightSaveOk
        recentWeightEntries = lw.last7().reversed()

        // Age and sex
        if let a = Int(ageStr), a > 0, a < 130 { ws.age = a }
        ws.sex = selectedSex

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            showSavedBadge = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) {
            withAnimation(.easeOut(duration: 0.25)) { showSavedBadge = false }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ProfileSettingsView()
    }
    .environmentObject(AppState())
}
