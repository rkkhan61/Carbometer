
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var goalText: String = ""
    @State private var showSavedMessage: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Daily Goal") {
                    TextField("e.g. 2000", text: $goalText)
                        .keyboardType(.numberPad)

                    Button("Save Goal") {
                        saveGoalTapped()
                    }
                    .disabled(!canSave)

                    if showSavedMessage {
                        Text("Saved ✅")
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Text("Current goal: \(appState.goals.dailyCalorieGoal) kcal")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Settings")
            .onAppear {
                // Pre-fill with the current goal so the user can edit it immediately.
                goalText = "\(appState.goals.dailyCalorieGoal)"
            }
        }
    }

    private var canSave: Bool {
        guard let value = Int(goalText) else { return false }
        return value > 0 && value <= 10000
    }

    private func saveGoalTapped() {
        guard let value = Int(goalText) else { return }
        appState.goals.dailyCalorieGoal = value

        showSavedMessage = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            showSavedMessage = false
        }
    }
}

#Preview {
    ContentView()
}
