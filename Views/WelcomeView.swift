import SwiftUI

struct WelcomeView: View {
    let onGetStarted: () -> Void

    private enum CTAState: Equatable { case idle, loading, success }

    @State private var animateIn   = false
    @State private var float       = false
    @State private var slideOffset: CGFloat = 0
    @State private var ctaPhase    = CTAState.idle

    @Environment(\.colorScheme) private var scheme

    private var bgBase: Color {
        scheme == .dark
            ? Color(red: 0.10, green: 0.11, blue: 0.15)
            : Color(.systemBackground)
    }

    private let proteinColor = Color(red: 0.88, green: 0.27, blue: 0.27)
    private let carbsColor   = Color(red: 0.94, green: 0.55, blue: 0.15)
    private let fatsColor    = Color(red: 0.25, green: 0.52, blue: 0.90)

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                header
                    .padding(.top, 24)
                    .padding(.bottom, 10)

                heroSection

                // Two equal spacers flank the chips so they sit vertically
                // centered in the open space between the hero and the slider.
                // Without this, a single Spacer below the chips pulls them
                // up against the hero and leaves a giant void below them.
                Spacer(minLength: 32)

                chips

                Spacer(minLength: 32)

                slider
                    .padding(.bottom, 24)

                footer
                    .padding(.bottom, 14)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                animateIn = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.90) {
                withAnimation(.easeInOut(duration: 2.8).repeatForever(autoreverses: true)) {
                    float.toggle()
                }
            }
        }
    }

    // MARK: - Background (unchanged)

    private var background: some View {
        ZStack {
            bgBase

            Circle()
                .fill(fatsColor.opacity(scheme == .dark ? 0.12 : 0.08))
                .frame(width: 340)
                .blur(radius: 70)
                .offset(x: 130, y: -210)

            Circle()
                .fill(carbsColor.opacity(scheme == .dark ? 0.09 : 0.06))
                .frame(width: 280)
                .blur(radius: 70)
                .offset(x: -130, y: 240)
        }
        .ignoresSafeArea()
    }

    // MARK: - Header
    // FIX 2: Replaced SF Symbol with Image("carbometer_icon") asset.

    private var header: some View {
        HStack(spacing: 9) {
            Image("carbometer_icon")
                .resizable()
                .scaledToFit()
                .frame(width: 30, height: 30)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

            Text("Carbometer")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Spacer()
        }
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : -18)
        .animation(.spring(response: 0.52, dampingFraction: 0.82), value: animateIn)
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack(alignment: .topTrailing) {
            // LEFT: headline — four intentional lines, each fits in 197pt column
            VStack(alignment: .leading, spacing: 2) {
                headlineLine("Your Daily", delay: 0.10)
                headlineLine("Guide to",  delay: 0.16)

                // "Smarter" line with small inline badge icon
                HStack(spacing: 7) {
                    ZStack {
                        Circle()
                            .fill(fatsColor)
                            .frame(width: 32, height: 32)
                        Image(systemName: "figure.run")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Text("Smarter")
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)
                }
                .opacity(animateIn ? 1 : 0)
                .offset(y: animateIn ? 0 : 14)
                .animation(
                    .spring(response: 0.54, dampingFraction: 0.80).delay(0.22),
                    value: animateIn
                )

                headlineLine("Tracking.", delay: 0.28)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, 130)   // reserves 130pt for the 145pt image

            // RIGHT: hero image — no x-offset overflow, fully inside ZStack bounds.
            // Float is driven by withAnimation repeatForever in .onAppear.
            // No .animation(value: float) modifier — that was overriding repeatForever.
            Image("WelcomeHero")
                .resizable()
                .scaledToFit()
                .frame(width: 145)
                .shadow(color: .black.opacity(scheme == .dark ? 0.40 : 0.18), radius: 20, y: 8)
                .offset(y: float ? -10 : 8)
                .opacity(animateIn ? 1 : 0)
                .scaleEffect(animateIn ? 1.0 : 0.82)
                .animation(
                    .spring(response: 0.60, dampingFraction: 0.72).delay(0.18),
                    value: animateIn
                )
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }

    @ViewBuilder
    private func headlineLine(_ text: String, delay: Double) -> some View {
        Text(text)
            .font(.system(size: 34, weight: .black, design: .rounded))  // 38 → 34pt
            .foregroundStyle(.primary)
            .opacity(animateIn ? 1 : 0)
            .offset(y: animateIn ? 0 : 14)
            .animation(
                .spring(response: 0.54, dampingFraction: 0.80).delay(delay),
                value: animateIn
            )
    }

    // MARK: - Macro Chips
    // Flanked by two equal Spacers so they sit vertically centered between
    // the hero and the slider — occupying the middle of the screen naturally.
    //
    // Animation fires AFTER headline + image settle (last headline delay 0.28s):
    //   Protein → 0.36s   Carbs → 0.44s   Fat → 0.52s
    // Each chip: fade 0→1 + rise 10pt→0 + scale 0.95→1.0.
    // response 0.52 / dampingFraction 0.80 = smooth, tasteful, not bouncy.

    private var chips: some View {
        HStack(spacing: 10) {
            macroChip("42g Protein", accent: proteinColor, delay: 0.36)
            macroChip("18g Carbs",   accent: carbsColor,   delay: 0.44)
            macroChip("22g Fat",     accent: fatsColor,    delay: 0.52)
        }
    }

    private func macroChip(_ label: String, accent: Color, delay: Double) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(accent)
                .frame(width: 8, height: 8)

            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
        // Staggered entrance: fade + upward drift + very subtle scale
        .opacity(animateIn ? 1 : 0)
        .offset(y: animateIn ? 0 : 10)
        .scaleEffect(animateIn ? 1.0 : 0.95)
        .animation(
            .spring(response: 0.52, dampingFraction: 0.80).delay(delay),
            value: animateIn
        )
    }

    // MARK: - Slide-to-Start

    private var slider: some View {
        GeometryReader { geo in
            let fullW     = geo.size.width
            let knobD: CGFloat = 66
            let maxOffset = fullW - knobD
            let progress  = maxOffset > 0 ? min(slideOffset / maxOffset, 1) : 0

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(scheme == .dark
                          ? Color.white.opacity(0.09)
                          : Color.black.opacity(0.07))
                    .frame(height: knobD)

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

                HStack(spacing: 4) {
                    Spacer()
                    Text("Slide to Start")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(scheme == .dark
                                         ? Color.white.opacity(0.58)
                                         : Color.black.opacity(0.52))
                    Image(systemName: "chevron.right.2")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(scheme == .dark
                                         ? Color.white.opacity(0.30)
                                         : Color.black.opacity(0.28))
                    Spacer(minLength: knobD + 10)
                }
                .opacity(1.0 - min(progress * 2.8, 1.0))

                knob
                    .frame(width: knobD, height: knobD)
                    .offset(x: slideOffset)
                    .shadow(
                        color: ctaPhase == .success
                            ? Color.green.opacity(0.50)
                            : fatsColor.opacity(0.42),
                        radius: 14, y: 4
                    )
                    .gesture(
                        DragGesture()
                            .onChanged { v in
                                guard ctaPhase == .idle else { return }
                                slideOffset = min(max(0, v.translation.width), maxOffset)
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
        .offset(y: animateIn ? 0 : 22)
        .animation(
            .spring(response: 0.54, dampingFraction: 0.80).delay(0.48),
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

    // MARK: - Footer (unchanged)

    private var footer: some View {
        Text("Private. Offline. Fast.")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .opacity(animateIn ? 1 : 0)
            .animation(.easeOut(duration: 0.4).delay(0.54), value: animateIn)
    }
}

#Preview {
    WelcomeView(onGetStarted: {})
}
