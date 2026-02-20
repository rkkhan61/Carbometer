
import SwiftUI

struct LogView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var vm: LogViewModel

    @State private var foodName: String = ""
    @State private var caloriesText: String = ""

    init() {
        _vm = StateObject(wrappedValue: LogViewModel(appState: AppState()))
        // Temporary placeholder; we replace it onAppear with the real environment AppState.
    }

    var body: some View {
        NavigationStack {
            VStack (spacing: 0) {
                
                HStack{
                    Text("Total today")
                        .font(.headline)
                    
                    Spacer()
                    
                    Text("\(appState.log.totalCalories) kcal")
                        .font(.title3)
                        .bold()
                }
                .padding()
                .background(.ultraThinMaterial)
                
                Divider()
                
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
                    ForEach(appState.log.items) { item in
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
            .onAppear {
                // Rebind vm to the real shared AppState from the environment
                vm.appState = appState
            }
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

#Preview {
    ContentView()
}
