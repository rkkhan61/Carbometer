
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("Carbometer")
                    .font(.largeTitle)
                    .bold()

                ZStack {
                    // Background ring
                    Circle()
                        .stroke(lineWidth: 18)
                        .opacity(0.15)

                    // Progress ring
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(style: StrokeStyle(lineWidth: 18, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.35), value: progress)

                    VStack(spacing: 6) {
                        Text("\(appState.log.totalCalories) / \(appState.goals.dailyCalorieGoal)")
                            .font(.title2)
                            .bold()

                        Text("kcal")
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 220, height: 220)
                .padding(.top, 8)

                VStack(spacing: 8) {
                    HStack {
                        Text("Calories remaining")
                            .font(.headline)
                        Spacer()
                        Text("\(caloriesRemaining) kcal")
                            .font(.headline)
                    }

                    HStack {
                        Text("Goal")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(appState.goals.dailyCalorieGoal) kcal")
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Text("Consumed")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(appState.log.totalCalories) kcal")
                            .foregroundStyle(.secondary)
                    }
                }
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                Spacer()
            }
            .padding()
            .navigationTitle("Dashboard")
        }
    }

    private var caloriesRemaining: Int {
        max(appState.goals.dailyCalorieGoal - appState.log.totalCalories, 0)
    }

    private var progress: Double {
        let goal = appState.goals.dailyCalorieGoal
        guard goal > 0 else { return 0 }
        let ratio = Double(appState.log.totalCalories) / Double(goal)
        return min(max(ratio, 0), 1)
    }
}

#Preview {
    ContentView()
}

