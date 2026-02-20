
import SwiftUI

struct LogView: View {
    @StateObject private var vm = LogViewModel()

    @State private var foodName: String = ""
    @State private var caloriesText: String = ""

    var body: some View {
        NavigationStack {
            VStack {
                Form {
                    Section("Add Food") {
                        TextField("Food name", text: $foodName)

                        TextField("Calories", text: $caloriesText)
                            .keyboardType(.numberPad)

                        Button("Add") {
                            addTapped()
                        }
                        .disabled(!canAdd)
                    }
                }

                List {
                    ForEach(vm.log.items) { item in
                        HStack {
                            Text(item.name)
                            Spacer()
                            Text("\(item.calories)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete(perform: vm.delete)
                }
            }
            .navigationTitle("Log")
        }
    }

    private var canAdd: Bool {
        !foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Int(caloriesText) != nil
    }

    private func addTapped() {
        guard let calories = Int(caloriesText) else { return }
        vm.addFood(name: foodName, calories: calories)
        foodName = ""
        caloriesText = ""
    }
}

#Preview { LogView() }
