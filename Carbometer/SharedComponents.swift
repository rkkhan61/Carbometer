import SwiftUI
import AVFoundation

// MARK: - Double.macroString
//
// Formats a macro gram value: whole numbers render without a decimal ("25"),
// fractional values render with one decimal place ("25.5").

extension Double {
    func macroString() -> String {
        rounded(.towardZero) == self ? "\(Int(self))" : String(format: "%.1f", self)
    }
}

// MARK: - PageDotsView
//
// Reusable pagination dots used in carousels.
// Active dot is an 18pt wide capsule; inactive dots are 6pt circles.
// Defaults to the color-scheme-aware opacities used in DashboardView.
// Pass explicit activeOpacity / inactiveOpacity to override (e.g. WellnessCarousel).

struct PageDotsView: View {
    let count: Int
    let current: Int
    var activeOpacity: Double?   = nil   // nil → colorScheme-aware (0.60 / 0.75)
    var inactiveOpacity: Double? = nil   // nil → colorScheme-aware (0.14 / 0.18)
    @Environment(\.colorScheme) private var cs

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { i in
                let active = i == current
                let aOpacity = activeOpacity   ?? (cs == .dark ? 0.75 : 0.60)
                let iOpacity = inactiveOpacity ?? (cs == .dark ? 0.18 : 0.14)
                Capsule()
                    .fill(Color.primary.opacity(active ? aOpacity : iOpacity))
                    .frame(width: active ? 18 : 6, height: 6)
                    .animation(.spring(response: 0.30, dampingFraction: 0.70), value: active)
            }
        }
    }
}

// MARK: - MacroTagView
//
// Small capsule pill showing a macro label and integer gram value.
// Used in history row summaries (ProgressScreenView).

// MARK: - CameraPermissionView
//
// Inline fallback card shown when the user has denied or restricted camera access.
// Used by both BarcodeScanView and ImageScanView. Parameterised by reason string
// so each flow can give context-appropriate copy.

struct CameraPermissionView: View {
    let reason: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "camera.fill")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.secondary)

            VStack(spacing: 6) {
                Text("Camera Access Required")
                    .font(.system(size: 15, weight: .semibold))
                Text(reason)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button("Open Settings") {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

// MARK: - MacroTagView

struct MacroTagView: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
            Text("\(value)")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(color.opacity(0.8))
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 2)
        .background(color.opacity(0.10))
        .clipShape(Capsule())
    }
}
