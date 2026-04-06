import SwiftUI

struct ProfileSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    // Placeholder state — persistence coming in a future update
    @State private var heightCm = "175"
    @State private var weightKg = "70"
    @State private var ageStr   = "28"
    @State private var selectedSex = 0   // 0 = Male, 1 = Female

    @FocusState private var focusedField: Field?
    private enum Field { case height, weight, age }

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    private var bmi: Double? {
        guard let h = Double(heightCm), let w = Double(weightKg), h > 0 else { return nil }
        return w / pow(h / 100.0, 2)
    }

    var body: some View {
        VStack(spacing: 0) {
            SubpageHeaderView(title: "Body Metrics") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    bmiHeroCard
                    metricsInputCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 36)
            }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
    }

    // MARK: - BMI Hero Card

    private var bmiHeroCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22)
                .fill(
                    LinearGradient(
                        colors: [bmiAccent.opacity(0.88), bmiAccent.opacity(0.48)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: bmiAccent.opacity(0.28), radius: 14, y: 6)

            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("BMI")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.80))

                    if let bmi {
                        Text(String(format: "%.1f", bmi))
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text(bmiLabel)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color.white.opacity(0.80))
                    } else {
                        Text("—")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("Enter your metrics below")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }

                Spacer()

                Image(systemName: "figure.stand")
                    .font(.system(size: 54, weight: .ultraLight))
                    .foregroundStyle(Color.white.opacity(0.18))
            }
            .padding(20)
        }
    }

    private var bmiAccent: Color {
        guard let bmi else { return Color(red: 0.25, green: 0.52, blue: 0.90) }
        if bmi < 18.5 { return Color(red: 0.25, green: 0.52, blue: 0.90) }
        if bmi < 25   { return Color(red: 0.20, green: 0.65, blue: 0.35) }
        if bmi < 30   { return Color(red: 0.94, green: 0.55, blue: 0.15) }
        return Color(red: 0.88, green: 0.27, blue: 0.27)
    }

    private var bmiLabel: String {
        guard let bmi else { return "" }
        if bmi < 18.5 { return "Underweight" }
        if bmi < 25   { return "Normal weight" }
        if bmi < 30   { return "Overweight" }
        return "Obese"
    }

    // MARK: - Metrics Input Card

    private var metricsInputCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color(red: 0.25, green: 0.52, blue: 0.90).opacity(0.12))
                            .frame(width: 36, height: 36)
                        Image(systemName: "ruler.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Color(red: 0.25, green: 0.52, blue: 0.90))
                    }

                    VStack(alignment: .leading, spacing: 1) {
                        Text("Your Measurements")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Placeholder — not yet persisted")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider().opacity(0.4)

                VStack(spacing: 0) {
                    metricRow(label: "Height", value: $heightCm, unit: "cm",
                              keyboard: .numberPad, field: .height)
                    Divider().opacity(0.28)
                    metricRow(label: "Weight", value: $weightKg, unit: "kg",
                              keyboard: .decimalPad, field: .weight)
                    Divider().opacity(0.28)
                    metricRow(label: "Age", value: $ageStr, unit: "yrs",
                              keyboard: .numberPad, field: .age)
                    Divider().opacity(0.28)
                    sexPickerRow
                }
            }
            .padding(18)
        }
    }

    @ViewBuilder
    private func metricRow(
        label: String,
        value: Binding<String>,
        unit: String,
        keyboard: UIKeyboardType,
        field: Field
    ) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.primary)

            Spacer()

            HStack(spacing: 4) {
                TextField("—", text: value)
                    .keyboardType(keyboard)
                    .focused($focusedField, equals: field)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .frame(width: 64)

                Text(unit)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .frame(width: 28, alignment: .leading)
            }
        }
        .padding(.vertical, 11)
    }

    private var sexPickerRow: some View {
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
        .padding(.vertical, 6)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        ProfileSettingsView()
    }
    .environmentObject(AppState())
}
