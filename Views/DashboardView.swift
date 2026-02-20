
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text("Carbometer")
                    .font(.largeTitle)
                    .bold()

                Text("Calories")
                    .font(.headline)

                Text("\(appState.log.totalCalories) / \(appState.goals.dailyCalorieGoal)")
                    .font(.title2)

                Spacer()
            }
            .padding()
            .navigationTitle("Dashboard")
        }
    }
}

#Preview {
    ContentView()
}
