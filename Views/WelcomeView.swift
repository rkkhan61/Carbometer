import SwiftUI

// MARK: - WelcomeView  (entry-flow coordinator)
//
// Manages the two-stage onboarding sequence:
// ContentView calls  WelcomeView(onGetStarted:)  — this contract is unchanged.

struct WelcomeView: View {
    let onGetStarted: () -> Void

    @State private var splashDone = false

    var body: some View {
        ZStack {
            if splashDone {
                OnboardingView(onGetStarted: onGetStarted)
                    .transition(.opacity)
            } else {
                SplashView {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        splashDone = true
                    }
                }
                .transition(.opacity)
            }
        }
    }
}

#Preview("Full flow") {
    WelcomeView(onGetStarted: {})
}

#Preview("Splash only") {
    SplashView(onComplete: {})
}

#Preview("Onboarding only") {
    OnboardingView(onGetStarted: {})
}
