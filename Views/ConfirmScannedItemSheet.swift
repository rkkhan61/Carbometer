import SwiftUI

struct ConfirmScannedItemSheet: View {
    let nutrition: ScannedNutrition
    let onConfirm: (_ calories: Int, _ protein: Double, _ carbs: Double, _ fat: Double) -> Void
    let onCancel: () -> Void

    @State private var quantityText: String = ""
    @Environment(\.colorScheme) private var cs

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatColor     = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    headerCard
                    quantityCard
                    if hasExtras { extrasCard }
                    confirmButton
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 32)
            }
            .background(pageBackground)
            .navigationTitle("Confirm Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onCancel() }
                }
            }
            .onAppear {
                quantityText = formatQuantity(nutrition.defaultQuantity)
            }
        }
    }

    // MARK: - Background

    private var pageBackground: Color {
        cs == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

    // MARK: - Header card

    private var headerCard: some View {
        VStack(spacing: 0) {
            // Product name row
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.green.opacity(cs == .dark ? 0.20 : 0.10))
                        .frame(width: 46, height: 46)
                    Image(systemName: "barcode")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(.green)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(nutrition.displayName)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(2)
                    Text(baseReferenceText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 16)

            cardDivider

            // Large calorie hero
            VStack(spacing: 4) {
                Text("\(calculatedCalories)")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                    .animation(.easeInOut(duration: 0.18), value: calculatedCalories)
                Text("kcal")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)

            cardDivider

            // Macro row
            HStack(spacing: 0) {
                macroCell(label: "Protein", value: calculatedProtein, color: proteinColor)
                macroDivider
                macroCell(label: "Carbs",   value: calculatedCarbs,   color: carbsColor)
                macroDivider
                macroCell(label: "Fat",     value: calculatedFat,     color: fatColor)
            }
            .padding(.vertical, 14)
        }
        .background(cardBackground)
    }

    // MARK: - Quantity card

    private var quantityCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Quantity")
                    .font(.system(size: 14, weight: .semibold))
                Text("Base: \(Int(nutrition.kcal.rounded())) kcal \(nutrition.basis.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 6) {
                TextField("e.g. 100", text: $quantityText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .frame(width: 90)
                Text(nutrition.quantityUnit)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(cardBackground)
    }

    // MARK: - Extras card

    private var extrasCard: some View {
        let rows = extraRows
        return VStack(alignment: .leading, spacing: 0) {
            Text("Additional Nutrition")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 18)
                .padding(.top, 14)
                .padding(.bottom, 10)

            ForEach(Array(rows.enumerated()), id: \.offset) { idx, row in
                if idx > 0 { cardDivider.padding(.leading, 18) }
                HStack {
                    Text(row.0)
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(row.1)
                        .font(.system(size: 14, weight: .medium))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }
            .padding(.bottom, 4)
        }
        .background(cardBackground)
    }

    // MARK: - Confirm button

    private var confirmButton: some View {
        Button {
            onConfirm(calculatedCalories, calculatedProtein, calculatedCarbs, calculatedFat)
        } label: {
            Text("Add to Log")
                .font(.system(size: 17, weight: .semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(canConfirm
                              ? Color.green
                              : Color.secondary.opacity(0.25))
                )
                .foregroundStyle(.white)
        }
        .disabled(!canConfirm)
        .buttonStyle(ScaleButtonStyle(scale: 0.97))
        .padding(.top, 4)
    }

    // MARK: - Sub-views

    @ViewBuilder
    private func macroCell(label: String, value: Double, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(formatG(value))
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
                .animation(.easeInOut(duration: 0.18), value: value)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var macroDivider: some View {
        Rectangle()
            .fill(Color.primary.opacity(cs == .dark ? 0.12 : 0.08))
            .frame(width: 1, height: 36)
    }

    private var cardDivider: some View {
        Divider().opacity(cs == .dark ? 0.18 : 0.35)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(cs == .dark ? Color(white: 0.14) : Color.white)
            .shadow(
                color: cs == .dark ? .black.opacity(0.40) : .black.opacity(0.07),
                radius: 12, y: 4
            )
    }

    // MARK: - Calculations

    private var parsedQuantity: Double? {
        let normalized = quantityText.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    private func scaled(_ base: Double) -> Double {
        guard let q = parsedQuantity else { return 0 }
        switch nutrition.basis {
        case .per100:     return base * (q / 100.0)
        case .perServing: return base * q
        }
    }

    private var calculatedCalories: Int    { max(Int(scaled(nutrition.kcal).rounded()), 0) }
    private var calculatedProtein:  Double { max(scaled(nutrition.protein), 0) }
    private var calculatedCarbs:    Double { max(scaled(nutrition.carbs),   0) }
    private var calculatedFat:      Double { max(scaled(nutrition.fat),     0) }

    private var canConfirm: Bool { parsedQuantity != nil && calculatedCalories > 0 }

    private var baseReferenceText: String {
        "\(Int(nutrition.kcal.rounded())) kcal \(nutrition.basis.rawValue)"
    }

    private var hasExtras: Bool { !extraRows.isEmpty }

    private var extraRows: [(String, String)] {
        var rows: [(String, String)] = []
        if let v = nutrition.sugar        { rows.append(("Sugar",    formatG(max(scaled(v), 0)))) }
        if let v = nutrition.fiber        { rows.append(("Fiber",    formatG(max(scaled(v), 0)))) }
        if let v = nutrition.saturatedFat { rows.append(("Sat. Fat", formatG(max(scaled(v), 0)))) }
        if let v = nutrition.sodium {
            let mg = Int((max(scaled(v), 0) * 1000).rounded())
            rows.append(("Sodium", "\(mg) mg"))
        }
        return rows
    }

    // MARK: - Helpers

    private func formatQuantity(_ value: Double) -> String {
        value.rounded() == value ? "\(Int(value))" : String(format: "%.1f", value)
    }

    private func formatG(_ value: Double) -> String {
        value < 10 ? String(format: "%.1fg", value) : "\(Int(value.rounded()))g"
    }
}
