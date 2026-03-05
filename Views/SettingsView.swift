import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    @State private var goalText: String = ""
    @State private var showSavedMessage: Bool = false
    @FocusState private var goalFieldFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    headerCard

                    settingsCard(title: "Daily Goal 🎯", systemImage: "target") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Set your daily calorie target.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 10) {
                                TextField("e.g. 2000", text: $goalText)
                                    .keyboardType(.numberPad)
                                    .focused($goalFieldFocused)
                                    .textFieldStyle(.roundedBorder)

                                Text("kcal")
                                    .foregroundStyle(.secondary)
                            }

                            Button {
                                saveGoalTapped()
                            } label: {
                                HStack {
                                    Spacer()
                                    Text("Save ✅")
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                    Spacer()
                                }
                                .padding(.vertical, 6)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!canSave)

                            if showSavedMessage {
                                Text("Saved ✅")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .transition(.opacity)
                            }
                        }
                    }

                    settingsCard(title: "About ℹ️", systemImage: "info.circle") {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Carbometer")
                                .font(.headline)

                            Text("Local-only calorie tracking with smart logging (barcode + on-device AI).")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer(minLength: 10)
                }
                .padding()
            }
            .navigationTitle("Settings")
            .onAppear {
                goalText = "\(appState.goals.dailyCalorieGoal)"
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { goalFieldFocused = false }
                }
            }
        }
    }

    private var headerCard: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.blue.opacity(0.9),
                    Color.blue.opacity(0.5),
                    Color.blue.opacity(0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(alignment: .leading, spacing: 10) {
                Text("Your goal 🎯")
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.9))

                Text("\(appState.goals.dailyCalorieGoal) kcal")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Text("Adjust your daily target any time.")
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(radius: 10, y: 6)
    }

    private func settingsCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)

                Text(title)
                    .font(.headline)

                Spacer()
            }

            content()
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var canSave: Bool {
        guard let value = Int(goalText) else { return false }
        return value > 0 && value <= 10000
    }

    private func saveGoalTapped() {
        guard let value = Int(goalText) else { return }

        appState.goals.dailyCalorieGoal = value
        showSavedMessage = true

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation(.easeInOut(duration: 0.2)) {
                showSavedMessage = false
            }
        }
    }
}

#Preview {
    ContentView()
}
