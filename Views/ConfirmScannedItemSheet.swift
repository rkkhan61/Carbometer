import SwiftUI

struct ConfirmScannedItemSheet: View {
    let nutrition: ScannedNutrition
    let onConfirm: (_ finalCalories: Int) -> Void
    let onCancel: () -> Void

    @State private var quantityText: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Item") {
                    Text(nutrition.displayName)
                        .font(.headline)
                }

                Section("Nutrition") {
                    HStack {
                        Text("Base")
                        Spacer()
                        Text(baseText)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Quantity")
                        Spacer()
                        TextField("e.g. 500", text: $quantityText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                    }

                    HStack {
                        Text("Calculated")
                        Spacer()
                        Text("\(calculatedCalories) kcal")
                            .bold()
                    }
                }

                Section {
                    Button {
                        onConfirm(calculatedCalories)
                    } label: {
                        Text("Add to log")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .disabled(!canConfirm)
                }
            }
            .navigationTitle("Confirm item")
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

    private var baseText: String {
        switch nutrition.basis {
        case .per100:
            return "\(Int(nutrition.kcal.rounded())) kcal \(nutrition.basis.rawValue)"
        case .perServing:
            return "\(Int(nutrition.kcal.rounded())) kcal \(nutrition.basis.rawValue)"
        }
    }

    private var canConfirm: Bool {
        parsedQuantity != nil && calculatedCalories > 0
    }

    private var parsedQuantity: Double? {
        // Allow both "12.5" and "12,5"
        let normalized = quantityText.replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    private var calculatedCalories: Int {
        guard let q = parsedQuantity else { return 0 }

        let result: Double
        switch nutrition.basis {
        case .per100:
            // kcal per 100 * (quantity / 100)
            result = nutrition.kcal * (q / 100.0)
        case .perServing:
            // kcal per serving * number of servings
            result = nutrition.kcal * q
        }

        return max(Int(result.rounded()), 0)
    }

    private func formatQuantity(_ value: Double) -> String {
        if value.rounded() == value {
            return "\(Int(value))"
        }
        return String(format: "%.1f", value)
    }
}
