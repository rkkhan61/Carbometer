import SwiftUI

// MARK: - OnboardingView
//
// Stage 2 of the onboarding entry flow.
// Centred layout: orbit-icon ring around the hero food image,
// headline + subheading below, slide-to-start CTA at the bottom.
// Calls onGetStarted() when the slider completes.

struct OnboardingView: View {
    let onGetStarted: () -> Void

    private enum CTAState: Equatable {
        case idle, loading, success
    }

    @State private var animateIn    = false
    @State private var heroPhase: Double = 0
    @State private var slideOffset: CGFloat = 0
    @State private var ctaPhase     = CTAState.idle

    @Environment(\.colorScheme) private var scheme

    private var bgBase: Color {
        scheme == .dark
            ? Color(red: 0.10, green: 0.11, blue: 0.15)
            : Color(.systemBackground)
    }

    // Reuse canonical app colours
    private let proteinColor = Color.macroProtein   // red
    private let carbsColor   = Color.macroCarbs     // amber
    private let fatsColor    = Color.macroFats      // blue

    // Four orbit-icon accent colours — one per macro/category
    private let calorieColor  = Color(red: 0.98, green: 0.57, blue: 0.18) // orange
    private let fitnessColor  = Color(red: 0.22, green: 0.72, blue: 0.50) // teal-green
    private let carbIconColor = Color(red: 0.82, green: 0.68, blue: 0.12) // golden

    private var heroFloatOffset: CGFloat {
        CGFloat(sin(heroPhase)) * 4
    }

    private var heroBreathScale: CGFloat {
        1.0 + CGFloat(cos(heroPhase)) * 0.006
    }

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                // Hero fills upper portion; bottom Spacer pushes CTA to foot
                heroArea
                    .padding(.top, 76)

                textSection
                    .padding(.top, 18)

                Spacer(minLength: 16)

                slider
                    .padding(.bottom, 14)

                trustText
                    .padding(.bottom, 16)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                animateIn = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.90) {
                withAnimation(.linear(duration: 3.2).repeatForever(autoreverses: false)) {
                    heroPhase = .pi * 2
                }
            }
        }
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            bgBase

            // Soft ambient glows — one warm, one cool
            Circle()
                .fill(calorieColor.opacity(scheme == .dark ? 0.09 : 0.06))
                .frame(width: 320)
                .blur(radius: 80)
                .offset(x: -110, y: -230)

            Circle()
                .fill(fatsColor.opacity(scheme == .dark ? 0.08 : 0.05))
                .frame(width: 300)
                .blur(radius: 80)
                .offset(x: 130, y: 190)
        }
        .ignoresSafeArea()
    }

    // MARK: - Hero Area
    //
    // ZStack: glow → food image → four orbit icons at NW / NE / SW / SE.
    // Orbit icons use offset() which is render-only (no layout impact), so
    // minHeight pins the ZStack to give them visual room without clipping.

    private var heroArea: some View {
        ZStack {
            // Warm glow centred behind the food image
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            fatsColor.opacity(scheme == .dark ? 0.20 : 0.13),
                            calorieColor.opacity(scheme == .dark ? 0.10 : 0.08),
                            .clear
                        ],
                        center: .center,
                        startRadius: 18,
                        endRadius: 150
                    )
                )
                .frame(width: 300, height: 300)
                .blur(radius: 10)
                .scaleEffect(1.0 + CGFloat(cos(heroPhase)) * 0.012)

            // Floating food image
            Image("WelcomeHero")
                .resizable()
                .scaledToFit()
                .frame(width: 194)
                .shadow(
                    color: fatsColor.opacity(scheme == .dark ? 0.28 : 0.16),
                    radius: 22, y: 10
                )
                .shadow(
                    color: .black.opacity(scheme == .dark ? 0.38 : 0.15),
                    radius: 24, y: 14
                )
                .offset(y: heroFloatOffset)
                .opacity(animateIn ? 1 : 0)
                .scaleEffect(animateIn ? heroBreathScale : 0.78)
                .animation(
                    .spring(response: 0.65, dampingFraction: 0.72).delay(0.12),
                    value: animateIn
                )

            // NW — Calories
            orbitIcon(symbol: "flame.fill",   accent: calorieColor,  delay: 0.26)
                .offset(x: -118, y: -102)

            // NE — Protein
            orbitIcon(symbol: "bolt.fill",    accent: proteinColor,  delay: 0.34)
                .offset(x:  118, y: -94)

            // SW — Fitness
            orbitIcon(symbol: "figure.run",   accent: fitnessColor,  delay: 0.42)
                .offset(x: -114, y:  102)

            // SE — Carbs
            orbitIcon(symbol: "leaf.fill",    accent: carbIconColor, delay: 0.50)
                .offset(x:  116, y:  104)
        }
        .frame(maxWidth: .infinity, minHeight: 314)
    }

    private func orbitIcon(symbol: String, accent: Color, delay: Double) -> some View {
        ZStack {
            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 50, height: 50)
                .shadow(
                    color: accent.opacity(scheme == .dark ? 0.38 : 0.22),
                    radius: 10, y: 4
                )

            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(accent)
        }
        .opacity(animateIn ? 1 : 0)
        .scaleEffect(animateIn ? 1.0 : 0.52)
        .animation(
            .spring(response: 0.52, dampingFraction: 0.68).delay(delay),
            value: animateIn
        )
    }

    // MARK: - Text Section

    private var textSection: some View {
        VStack(spacing: 20) {
            Text("Track your nutrition\neffortlessly.")
                .font(.system(size: 27, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 12)
                .animation(
                    .spring(response: 0.54, dampingFraction: 0.80).delay(0.36),
                    value: animateIn
                )

            Text("Eat well, Live Well, Track Smarter.")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 8)
                .animation(
                    .spring(response: 0.54, dampingFraction: 0.80).delay(0.44),
                    value: animateIn
                )
        }
    }

    // MARK: - Slide-to-Start
    //
    // Interaction and haptics unchanged from original WelcomeView.

    private var slider: some View {
        GeometryReader { geo in
            let fullW     = geo.size.width
            let knobD: CGFloat = 66
            let maxOffset = fullW - knobD
            let progress  = maxOffset > 0 ? min(slideOffset / maxOffset, 1) : 0

            ZStack(alignment: .leading) {
                // Track
                Capsule()
                    .fill(
                        scheme == .dark
                        ? Color.white.opacity(0.12)
                        : Color.black.opacity(0.085)
                    )
                    .frame(height: knobD)

                // Fill
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: ctaPhase == .success
                                ? [Color.green.opacity(0.75), Color.green.opacity(0.38)]
                                : [fatsColor.opacity(0.55), fatsColor.opacity(0.22)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(slideOffset + knobD, knobD), height: knobD)
                    .animation(ctaPhase != .idle ? .spring() : .none, value: ctaPhase)

                // Label
                HStack(spacing: 4) {
                    Spacer()
                    Text("Slide to Start")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(
                            scheme == .dark
                            ? Color.white.opacity(0.58)
                            : Color.black.opacity(0.52)
                        )
                    Image(systemName: "chevron.right.2")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(
                            scheme == .dark
                            ? Color.white.opacity(0.30)
                            : Color.black.opacity(0.28)
                        )
                    Spacer(minLength: knobD + 10)
                }
                .opacity(1.0 - min(progress * 2.8, 1.0))

                // Knob
                knob
                    .frame(width: knobD, height: knobD)
                    .offset(x: slideOffset)
                    .shadow(
                        color: ctaPhase == .success
                            ? Color.green.opacity(0.50)
                            : fatsColor.opacity(scheme == .dark ? 0.52 : 0.44),
                        radius: 16, y: 5
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                guard ctaPhase == .idle else { return }
                                slideOffset = min(max(0, value.translation.width), maxOffset)
                            }
                            .onEnded { _ in
                                guard ctaPhase == .idle else { return }
                                if slideOffset > maxOffset * 0.82 {
                                    triggerSuccess(maxOffset: maxOffset)
                                } else {
                                    withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                                        slideOffset = 0
                                    }
                                }
                            }
                    )
            }
        }
        .frame(height: 66)
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 20)
        .animation(
            .spring(response: 0.54, dampingFraction: 0.80).delay(0.52),
            value: animateIn
        )
    }

    private var knob: some View {
        ZStack {
            Circle()
                .fill(ctaPhase == .success ? Color.green : fatsColor)
                .animation(.spring(response: 0.32, dampingFraction: 0.72), value: ctaPhase)

            switch ctaPhase {
            case .idle:
                Image(systemName: "chevron.right")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .transition(.scale.combined(with: .opacity))
            case .loading:
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.1)
                    .transition(.opacity)
            case .success:
                Image(systemName: "checkmark")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .transition(.scale(scale: 0.3).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.68), value: ctaPhase)
    }

    private func triggerSuccess(maxOffset: CGFloat) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            slideOffset = maxOffset
            ctaPhase    = .loading
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.68) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.62)) {
                ctaPhase = .success
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.35) {
            onGetStarted()
        }
    }

    // MARK: - Trust Text

    private var trustText: some View {
        Text("No login or account needed  ·  All data stored locally")
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(
                scheme == .dark
                    ? Color.white.opacity(0.58)
                    : Color.black.opacity(0.50)
            )
            .multilineTextAlignment(.center)
            .opacity(animateIn ? 1 : 0)
            .animation(.easeOut(duration: 0.4).delay(0.58), value: animateIn)
    }
}

#Preview {
    OnboardingView(onGetStarted: {})
}
