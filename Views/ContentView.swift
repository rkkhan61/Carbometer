//
//

import SwiftUI

struct ContentView: View {
    let goals = UserGoals()
    let log = DailyLog()

    var body: some View {
        VStack(spacing: 12) {
            Text("Carbometer")
                .font(.largeTitle)
                .bold()

            Text("\(log.totalCalories) / \(goals.dailyCalorieGoal)")
                .font(.headline)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}


