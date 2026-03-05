import SwiftUI

struct WelcomeView: View {
    let onGetStarted: () -> Void

    @State private var animateIn = false

    var body: some View {
        ZStack {
            // Background gradient (clean tech style)
            LinearGradient(
                colors: [
                    Color.blue.opacity(0.85),
                    Color.blue.opacity(0.35),
                    Color.white
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Subtle glow blob
            Circle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 320, height: 320)
                .blur(radius: 10)
                .offset(x: 120, y: -220)
                .opacity(animateIn ? 1 : 0)

            VStack(spacing: 22) {
                Spacer()

                // Icon / "graphic"
                ZStack {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 130, height: 130)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                        )

                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 68, weight: .bold))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Color.white)
                }
                .scaleEffect(animateIn ? 1.0 : 0.85)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 14)
                .animation(.spring(response: 0.7, dampingFraction: 0.75), value: animateIn)

                VStack(spacing: 10) {
                    Text("Carbometer")
                        .font(.system(size: 38, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .opacity(animateIn ? 1 : 0)
                        .offset(y: animateIn ? 0 : 10)
                        .animation(.easeOut(duration: 0.55).delay(0.1), value: animateIn)

                    Text("Smarter calorie tracking with barcode + AI logging")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Color.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                        .opacity(animateIn ? 1 : 0)
                        .offset(y: animateIn ? 0 : 10)
                        .animation(.easeOut(duration: 0.55).delay(0.2), value: animateIn)
                }

                Spacer()

                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onGetStarted()
                } label: {
                    HStack {
                        Text("Get Started")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .bold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(.white)
                .foregroundStyle(.blue)
                .padding(.horizontal, 22)
                .padding(.bottom, 24)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 14)
                .animation(.easeOut(duration: 0.55).delay(0.3), value: animateIn)
            }
        }
        .onAppear {
            animateIn = true
        }
    }
}

#Preview {
    WelcomeView(onGetStarted: {})
}
