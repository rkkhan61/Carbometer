import SwiftUI

// MARK: - SplashView
//
// Stage 1 of the onboarding entry flow.
// Displays the Carbometer logo centred on a clean adaptive background,
// with a subtle loading indicator, then calls onComplete after ~2.2 s.
// WelcomeView owns the transition to OnboardingView.

struct SplashView: View {
    let onComplete: () -> Void

    @State private var opacity: Double = 0
    @State private var logoScale: CGFloat = 0.86
    @State private var loaderOpacity: Double = 0
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            background

            // Centered logo stack
            VStack(spacing: 16) {
                Image("carbometer_icon")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 102, height: 102)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(
                        color: .black.opacity(scheme == .dark ? 0.45 : 0.13),
                        radius: 22, y: 8
                    )

                Text("Carbometer")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
            }
            .opacity(opacity)
            .scaleEffect(logoScale)

            // Subtle loading indicator — bottom quarter of screen
            VStack {
                Spacer()
                ProgressView()
                    .tint(.secondary)
                    .scaleEffect(0.82)
                    .opacity(loaderOpacity)
                    .padding(.bottom, 56)
            }
        }
        .onAppear {
            // Logo fades in and scales up
            withAnimation(.easeOut(duration: 0.42)) {
                opacity    = 1
                logoScale  = 1.0
            }
            // Loader appears slightly later so it feels intentional, not instant
            withAnimation(.easeIn(duration: 0.30).delay(0.55)) {
                loaderOpacity = 0.65
            }
            // Advance to onboarding after hold time
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                onComplete()
            }
        }
    }

    private var background: some View {
        ZStack {
            scheme == .dark
                ? Color(red: 0.10, green: 0.11, blue: 0.15)
                : Color(.systemBackground)

            Circle()
                .fill(Color(red: 0.98, green: 0.57, blue: 0.18).opacity(scheme == .dark ? 0.09 : 0.06))
                .frame(width: 320)
                .blur(radius: 80)
                .offset(x: -110, y: -230)

            Circle()
                .fill(Color.macroFats.opacity(scheme == .dark ? 0.08 : 0.05))
                .frame(width: 300)
                .blur(radius: 80)
                .offset(x: 130, y: 190)
        }
        .ignoresSafeArea()
    }
}

#Preview {
    SplashView(onComplete: {})
}
