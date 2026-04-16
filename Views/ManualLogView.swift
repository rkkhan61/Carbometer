import SwiftUI

struct ManualLogView: View {
    private enum Field: Hashable {
        case name, calories, protein, carbs, fats
    }

    @ObservedObject var vm: LogViewModel
    private let initialFoodName: String?
    private let notice: String?
    private let onDone: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Field?

    @State private var didAddSuccessfully = false
    @State private var foodName = ""
    @State private var caloriesText = ""
    @State private var proteinText = ""
    @State private var carbsText = ""
    @State private var fatsText = ""
    @State private var suggestions: [Food101Entry] = []
    @State private var selectedFood101: Food101Entry? = nil
    @State private var selectedPortion: PortionSize = .medium

    init(vm: LogViewModel, initialFoodName: String? = nil, notice: String? = nil, onDone: (() -> Void)? = nil) {
        self._vm = ObservedObject(wrappedValue: vm)
        self.initialFoodName = initialFoodName
        self.notice = notice
        self.onDone = onDone
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if let notice {
                    HStack(alignment: .top, spacing: 8) {
                        Text("🔍")
                        Text(notice)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color.orange.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                foodNameSection
                if selectedFood101 != nil { portionSection }
                nutritionSection
                addButton
            }
            .padding()
        }
        .navigationTitle("Manual Log")
        .navigationBarTitleDisplayMode(.inline)
        .scrollDismissesKeyboard(.interactively)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focused = nil }
            }
            if didAddSuccessfully {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done ✓") {
                        if let onDone { onDone() } else { dismiss() }
                    }
                    .fontWeight(.medium)
                }
            }
        }
        .onAppear {
            guard let name = initialFoodName, !name.isEmpty else { return }
            if let entry = Food101Service.shared.lookup(label: name) {
                applySuggestion(entry)
            } else {
                foodName = name
            }
        }
    }

    // MARK: - Sections

    private var foodNameSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            sectionLabel("Food Name 🍛")

            VStack(alignment: .leading, spacing: 0) {
                styledTextField(
                    placeholder: "e.g. Apple Pie",
                    text: $foodName,
                    field: .name,
                    keyboard: .default
                )
                .textInputAutocapitalization(.words)
                .submitLabel(.next)
                .onSubmit { focused = .calories }
                .onChange(of: foodName) { _, newValue in
                    let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                    if let sel = selectedFood101, sel.label != trimmed {
                        selectedFood101 = nil
                    }
                    suggestions = selectedFood101 == nil
                        ? Food101Service.shared.search(query: trimmed)
                        : []
                }

                if !suggestions.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, entry in
                            Button {
                                applySuggestion(entry)
                            } label: {
                                Text(entry.label)
                                    .font(.subheadline)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.primary)

                            if index < suggestions.count - 1 {
                                Divider().padding(.leading, 12)
                            }
                        }
                    }
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                    .padding(.top, 4)
                }
            }
        }
    }

    private var portionSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                sectionLabel("Portion Size")
                Spacer()
                Button {
                    selectedFood101 = nil
                    suggestions = []
                } label: {
                    Text("Clear")
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
            }

            Picker("Portion", selection: $selectedPortion) {
                ForEach(PortionSize.allCases) { portion in
                    Text(portion.rawValue).tag(portion)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedPortion) { _, newPortion in
                if let food = selectedFood101 {
                    applyNutrition(from: food, portion: newPortion)
                }
            }
        }
    }

    private var nutritionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("Nutrition")

            labeledField(
                label: "Calories 🔥",
                placeholder: "e.g. 350",
                text: $caloriesText,
                field: .calories,
                keyboard: .numberPad
            )

            HStack(spacing: 12) {
                labeledField(
                    label: "Protein 💪",
                    placeholder: "g",
                    text: $proteinText,
                    field: .protein,
                    keyboard: .decimalPad
                )
                labeledField(
                    label: "Carbs 🍞",
                    placeholder: "g",
                    text: $carbsText,
                    field: .carbs,
                    keyboard: .decimalPad
                )
                labeledField(
                    label: "Fats 🥑",
                    placeholder: "g",
                    text: $fatsText,
                    field: .fats,
                    keyboard: .decimalPad
                )
            }

            Text("Macros are optional — leave blank to save as 0g.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var addButton: some View {
        Button {
            addTapped()
        } label: {
            HStack {
                Spacer()
                Text("Add ✅")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .disabled(!canAdd)
    }

    // MARK: - Field helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
    }

    private func labeledField(
        label: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        keyboard: UIKeyboardType
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            styledTextField(placeholder: placeholder, text: text, field: field, keyboard: keyboard)
        }
    }

    private func styledTextField(
        placeholder: String,
        text: Binding<String>,
        field: Field,
        keyboard: UIKeyboardType
    ) -> some View {
        TextField(placeholder, text: text)
            .keyboardType(keyboard)
            .focused($focused, equals: field)
            .padding(10)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Logic

    private var canAdd: Bool {
        !foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Int(caloriesText) != nil
    }

    private func addTapped() {
        guard let calories = Int(caloriesText) else { return }
        vm.addFood(
            name: foodName.trimmingCharacters(in: .whitespacesAndNewlines),
            calories: calories,
            protein: Double(proteinText) ?? 0,
            carbs: Double(carbsText) ?? 0,
            fats: Double(fatsText) ?? 0
        )
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        clearFields()
        didAddSuccessfully = true
    }

    private func clearFields() {
        foodName = ""
        caloriesText = ""
        proteinText = ""
        carbsText = ""
        fatsText = ""
        selectedFood101 = nil
        suggestions = []
        focused = nil
    }

    private func applySuggestion(_ entry: Food101Entry) {
        selectedFood101 = entry
        selectedPortion = .medium
        foodName = entry.label
        suggestions = []
        applyNutrition(from: entry, portion: .medium)
        focused = nil
    }

    private func applyNutrition(from entry: Food101Entry, portion: PortionSize) {
        let n = entry.nutrition(for: portion)
        caloriesText = "\(n.calories)"
        proteinText  = n.protein.macroString()
        carbsText    = n.carbs.macroString()
        fatsText     = n.fats.macroString()
    }
}
