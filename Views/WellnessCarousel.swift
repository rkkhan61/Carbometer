import SwiftUI
import CoreMotion

// MARK: - WellnessCarouselSection
//
// Horizontally swipeable 4-card section for body metrics and wellness.
// Cards: Weight · BMI · Breathe · Steps
//
// Pagination dots are rendered OUTSIDE the TabView to avoid the
// padding-hack collision with card content and to guarantee visibility
// in both light and dark mode.

struct WellnessCarouselSection: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var pedometer = PedometerService()
    @State private var page = 0
    // Bumped after any write to LocalWeightStore so BMI card re-reads fresh data
    @State private var dataVersion = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Wellness")
                .font(.system(size: 15, weight: .semibold))
                .padding(.horizontal, 2)

            // Cards — dots NOT inside here
            TabView(selection: $page) {
                WeightCard(dataVersion: dataVersion, onSave: { dataVersion += 1 })
                    .tag(0)
                BMICard(dataVersion: dataVersion)
                    .tag(1)
                BreatheCard()
                    .tag(2)
                StepsCard(pedometer: pedometer)
                    .tag(3)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 172)

            // Custom pagination dots — outside the card, below the carousel
            WellnessPageDots(count: 4, current: page)
                .frame(maxWidth: .infinity)
        }
        .onChange(of: appState.resetVersion) { _, _ in
            // Re-seed cards so they reflect the cleared stores
            dataVersion += 1
        }
    }
}

// MARK: - Pagination Dots
//
// Active dot is a wider capsule. Inactive dots are small circles.
// Uses Color.primary at varying opacities so they adapt cleanly
// to both light and dark backgrounds without disappearing.

struct WellnessPageDots: View {
    let count: Int
    let current: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == current
                          ? Color.primary.opacity(0.55)
                          : Color.primary.opacity(0.20))
                    .frame(width: i == current ? 18 : 6, height: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: current)
            }
        }
    }
}

// MARK: - Shared card background
// Consistent with the rest of the Progress screen's CardSurface pattern.

private struct WellnessSurface: View {
    @Environment(\.colorScheme) private var cs
    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(cs == .dark ? Color(white: 0.14) : Color.white)
            .shadow(
                color: cs == .dark ? .black.opacity(0.42) : .black.opacity(0.06),
                radius: cs == .dark ? 10 : 14,
                y: cs == .dark ? 3 : 5
            )
    }
}

// MARK: - Convenience: card container
private struct WCard<Content: View>: View {
    let content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }

    var body: some View {
        ZStack(alignment: .topLeading) {
            WellnessSurface()
            content()
                .padding(16)
        }
        .padding(.horizontal, 2)
    }
}

// ============================================================
// MARK: - Weight Card
// ============================================================

private struct WeightCard: View {
    let dataVersion: Int
    let onSave: () -> Void

    @Environment(\.colorScheme) private var cs
    @State private var editKg: Double = 70.0
    @State private var justSaved = false

    private let purple = Color(red: 0.55, green: 0.33, blue: 0.82)
    private let store = LocalWeightStore.shared

    // Computed fresh each render
    private var last7: [WeightEntry] { store.last7() }
    private var latestKg: Double? { store.latestEntry()?.kilograms }
    private var todayKg: Double? { store.todayEntry()?.kilograms }
    private var targetKg: Double? { store.targetWeightKg }

    var body: some View {
        WCard {
            VStack(alignment: .leading, spacing: 0) {
                // ── Header row ──────────────────────────────────────────────
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(purple.opacity(cs == .dark ? 0.18 : 0.10))
                            .frame(width: 30, height: 30)
                        Image(systemName: "scalemass.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(purple.opacity(cs == .dark ? 0.85 : 0.75))
                    }
                    Text("Weight")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if let t = targetKg {
                        VStack(alignment: .trailing, spacing: 0) {
                            Text(String(format: "%.1f kg", t))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(purple.opacity(0.8))
                            Text("goal")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Divider().padding(.vertical, 8).opacity(0.5)

                // ── Latest weight + sparkline ────────────────────────────────
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        if let w = todayKg ?? latestKg {
                            Text(String(format: "%.1f", w))
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(todayKg != nil ? purple : .primary)
                            Text(todayKg != nil ? "today" : "last logged")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        } else {
                            Text("—")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundStyle(.secondary)
                            Text("no data yet")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    WeightSparkline(entries: last7, accentColor: purple)
                        .frame(maxWidth: 90, maxHeight: 32)
                }

                Spacer(minLength: 6)

                // ── Stepper + save ────────────────────────────────────────────
                HStack(spacing: 6) {
                    // Minus
                    Button {
                        editKg = max(20, (editKg * 10 - 1).rounded() / 10)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color.secondary.opacity(0.45))
                    }
                    .buttonStyle(.plain)

                    // Current edit value
                    Text(String(format: "%.1f kg", editKg))
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(minWidth: 72, alignment: .center)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(cs == .dark ? 0.12 : 0.07))
                        .clipShape(RoundedRectangle(cornerRadius: 8))

                    // Plus
                    Button {
                        editKg = min(300, (editKg * 10 + 1).rounded() / 10)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(purple.opacity(0.8))
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    // Save
                    Button {
                        store.save(kilograms: editKg)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { justSaved = true }
                        onSave()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                            withAnimation { justSaved = false }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: justSaved ? "checkmark" : "square.and.arrow.down")
                                .font(.system(size: 11, weight: .semibold))
                            Text(justSaved ? "Saved" : "Log")
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(justSaved ? Color.green : purple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background((justSaved ? Color.green : purple).opacity(cs == .dark ? 0.18 : 0.10))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onAppear { seedEditWeight() }
        .onChange(of: dataVersion) { _, _ in seedEditWeight() }
    }

    private func seedEditWeight() {
        if let w = store.todayEntry()?.kilograms {
            editKg = w
        } else if let w = store.latestEntry()?.kilograms {
            editKg = w
        } else {
            editKg = 70.0   // default when no history exists (fresh install or after reset)
        }
    }
}

// Mini line + dot sparkline for the weight card
private struct WeightSparkline: View {
    let entries: [WeightEntry]
    let accentColor: Color

    var body: some View {
        GeometryReader { geo in
            if entries.count >= 2 {
                let weights = entries.map { $0.kilograms }
                let lo = weights.min() ?? 0
                let hi = weights.max() ?? 1
                let range = max(hi - lo, 1.0)
                let w = geo.size.width
                let h = geo.size.height
                let n = entries.count

                let xPos: (Int) -> CGFloat = { i in w * CGFloat(i) / CGFloat(n - 1) }
                let yPos: (Double) -> CGFloat = { v in h * (1 - CGFloat(v - lo) / CGFloat(range)) }

                ZStack {
                    // Line
                    Path { path in
                        for (i, e) in entries.enumerated() {
                            let pt = CGPoint(x: xPos(i), y: yPos(e.kilograms))
                            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                        }
                    }
                    .stroke(accentColor.opacity(0.35), lineWidth: 1.5)

                    // Dots
                    ForEach(entries.indices, id: \.self) { i in
                        let isToday = Calendar.current.isDateInToday(entries[i].date)
                        Circle()
                            .fill(isToday ? accentColor : accentColor.opacity(0.35))
                            .frame(width: isToday ? 6 : 4, height: isToday ? 6 : 4)
                            .position(x: xPos(i), y: yPos(entries[i].kilograms))
                    }
                }
            } else if entries.count == 1 {
                Circle()
                    .fill(accentColor)
                    .frame(width: 6, height: 6)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
            }
        }
    }
}

// ============================================================
// MARK: - BMI Card
// ============================================================

private struct BMICard: View {
    let dataVersion: Int

    @Environment(\.colorScheme) private var cs
    @State private var editHeightCm: Double = 170
    private let store = LocalWeightStore.shared

    private let teal = Color(red: 0.20, green: 0.68, blue: 0.62)

    private var latestWeightKg: Double? { store.latestEntry()?.kilograms }
    private var bmi: Double? {
        guard let w = latestWeightKg else { return nil }
        let hM = store.heightCm / 100.0
        guard hM > 0 else { return nil }
        return w / (hM * hM)
    }

    private struct BMICategory {
        let label: String
        let color: Color
    }

    private func category(for bmi: Double) -> BMICategory {
        switch bmi {
        case ..<18.5: return .init(label: "Underweight", color: Color(red: 0.32, green: 0.48, blue: 0.88))
        case 18.5..<25: return .init(label: "Normal",    color: .green)
        case 25..<30:   return .init(label: "Overweight", color: Color(red: 0.94, green: 0.55, blue: 0.15))
        default:         return .init(label: "Obese",     color: Color(red: 0.88, green: 0.27, blue: 0.27))
        }
    }

    var body: some View {
        WCard {
            VStack(alignment: .leading, spacing: 0) {
                // ── Header ────────────────────────────────────────────────────
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(teal.opacity(cs == .dark ? 0.18 : 0.10))
                            .frame(width: 30, height: 30)
                        Image(systemName: "figure.stand")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(teal.opacity(cs == .dark ? 0.85 : 0.75))
                    }
                    Text("BMI")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    if !store.heightWasSet {
                        Text("Set height →")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }
                }

                Divider().padding(.vertical, 8).opacity(0.5)

                // ── BMI value area ─────────────────────────────────────────────
                if let bmi {
                    let cat = category(for: bmi)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(String(format: "%.1f", bmi))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(cat.label)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(cat.color)
                            if let w = latestWeightKg {
                                Text(String(format: "%.1f kg · %d cm", w, Int(store.heightCm)))
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } else if latestWeightKg == nil {
                    Text("Log your weight first")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                } else {
                    Text("Set your height below")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                }

                Spacer(minLength: 6)

                // ── Height stepper ────────────────────────────────────────────
                HStack(spacing: 0) {
                    Text("Height")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        editHeightCm = max(100, editHeightCm - 1)
                        store.heightCm = editHeightCm
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(Color.secondary.opacity(0.45))
                    }
                    .buttonStyle(.plain)

                    Text("\(Int(editHeightCm)) cm")
                        .font(.system(size: 13, weight: .semibold))
                        .frame(width: 60, alignment: .center)

                    Button {
                        editHeightCm = min(250, editHeightCm + 1)
                        store.heightCm = editHeightCm
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(teal.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .onAppear { editHeightCm = store.heightCm }
        .onChange(of: dataVersion) { _, _ in editHeightCm = store.heightCm }
    }
}

// ============================================================
// MARK: - Breathe Card
// ============================================================

private enum BreathPhase: String, CaseIterable {
    case ready   = "Ready"
    case inhale  = "Inhale"
    case hold    = "Hold"
    case exhale  = "Exhale"

    var duration: Double {
        switch self {
        case .ready:  return 0
        case .inhale: return 4
        case .hold:   return 2
        case .exhale: return 4
        }
    }

    var targetScale: CGFloat {
        switch self {
        case .ready, .exhale: return 1.0
        case .inhale, .hold:  return 1.32
        }
    }

    var next: BreathPhase {
        switch self {
        case .ready:  return .inhale
        case .inhale: return .hold
        case .hold:   return .exhale
        case .exhale: return .inhale
        }
    }
}

private struct BreatheCard: View {
    @Environment(\.colorScheme) private var cs
    @State private var phase: BreathPhase = .ready
    @State private var circleScale: CGFloat = 1.0
    @State private var isRunning = false

    private let indigo = Color(red: 0.32, green: 0.48, blue: 0.88)
    private let cycleLabel = "4 · 2 · 4"

    var body: some View {
        WCard {
            HStack(spacing: 16) {
                // ── Animated breathing circle ────────────────────────────────
                ZStack {
                    // Outer glow ring
                    Circle()
                        .fill(indigo.opacity(cs == .dark ? 0.08 : 0.06))
                        .frame(width: 88, height: 88)
                        .scaleEffect(circleScale * 1.15)

                    // Main circle
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [indigo.opacity(cs == .dark ? 0.55 : 0.40), indigo.opacity(0.25)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 88, height: 88)
                        .scaleEffect(circleScale)

                    // Phase label inside circle
                    Text(phase.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(cs == .dark ? Color.white.opacity(0.9) : indigo)
                }
                .frame(width: 88, height: 88)

                // ── Right side ────────────────────────────────────────────────
                VStack(alignment: .leading, spacing: 10) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Breathe")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Text(cycleLabel + " pattern")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                    }

                    Spacer(minLength: 0)

                    Button {
                        isRunning ? stopBreathing() : startBreathing()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 11, weight: .semibold))
                            Text(isRunning ? "Pause" : "Start")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(isRunning ? Color.secondary : indigo)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background((isRunning ? Color.secondary : indigo).opacity(cs == .dark ? 0.18 : 0.10))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxHeight: .infinity, alignment: .leading)
            }
        }
        .onDisappear { stopBreathing() }
    }

    private func startBreathing() {
        isRunning = true
        advanceTo(.inhale)
    }

    private func stopBreathing() {
        isRunning = false
        phase = .ready
        withAnimation(.easeOut(duration: 0.6)) { circleScale = 1.0 }
    }

    private func advanceTo(_ next: BreathPhase) {
        guard isRunning else { return }
        phase = next
        withAnimation(.easeInOut(duration: next.duration)) {
            circleScale = next.targetScale
        }
        // Light haptic on each phase change
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()

        guard next.duration > 0 else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + next.duration) { [next] in
            guard isRunning else { return }
            advanceTo(next.next)
        }
    }
}

// ============================================================
// MARK: - Steps Card
// ============================================================

private struct StepsCard: View {
    @ObservedObject var pedometer: PedometerService
    @Environment(\.colorScheme) private var cs

    private let stepGoal = 10_000
    private let green = Color(red: 0.20, green: 0.68, blue: 0.62)

    var body: some View {
        WCard {
            VStack(alignment: .leading, spacing: 0) {
                // ── Header ────────────────────────────────────────────────────
                HStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(green.opacity(cs == .dark ? 0.18 : 0.10))
                            .frame(width: 30, height: 30)
                        Image(systemName: "figure.walk")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(green.opacity(cs == .dark ? 0.85 : 0.75))
                    }
                    Text("Steps")
                        .font(.system(size: 14, weight: .semibold))
                    Spacer()
                    Text("Today")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                Divider().padding(.vertical, 8).opacity(0.5)

                // ── Content ───────────────────────────────────────────────────
                switch pedometer.stepState {
                case .loading:
                    HStack {
                        Spacer()
                        VStack(spacing: 6) {
                            ProgressView()
                                .tint(green)
                            Text("Loading steps…")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(.top, 10)

                case .unavailable:
                    stepUnavailableView(message: "Step counting not\navailable on this device.")

                case .denied:
                    stepUnavailableView(message: "Motion access needed.\nEnable in Settings.")

                case .counted(let steps):
                    let progress = min(Double(steps) / Double(stepGoal), 1.0)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(steps.formatted())
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundStyle(progress >= 1 ? green : .primary)
                                .contentTransition(.numericText())
                            Text("steps")
                                .font(.system(size: 13))
                                .foregroundStyle(.secondary)
                        }

                        // Progress bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.secondary.opacity(0.1))
                                Capsule()
                                    .fill(progress >= 1 ? green : green.opacity(0.55))
                                    .frame(width: geo.size.width * progress)
                                    .animation(.spring(response: 0.5, dampingFraction: 0.75), value: progress)
                            }
                        }
                        .frame(height: 6)

                        HStack {
                            Text(progress >= 1 ? "Goal reached! 🎉" : "\(Int((1 - progress) * Double(stepGoal))) to go")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("Goal: \(stepGoal.formatted())")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer(minLength: 0)
            }
        }
        .onAppear { pedometer.refresh() }
    }

    @ViewBuilder
    private func stepUnavailableView(message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.circle")
                .foregroundStyle(.secondary)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 6)
    }
}
