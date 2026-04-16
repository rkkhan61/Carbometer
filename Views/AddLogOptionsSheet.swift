import SwiftUI

struct AddLogOptionsSheet: View {
    @ObservedObject var vm: LogViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Text("How would you like to log food? 🍽️")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 4)

                    NavigationLink {
                        ManualLogView(vm: vm, onDone: { dismiss() })
                    } label: {
                        optionCard(
                            emoji: "✍️",
                            title: "Log Food",
                            subtitle: "Type food name, calories & macros",
                            tint: .blue
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        BarcodeScanView(vm: vm, onDone: { dismiss() })
                    } label: {
                        optionCard(
                            emoji: "🔎",
                            title: "Barcode Scan",
                            subtitle: "Scan a product barcode to auto-fill nutrition",
                            tint: .green
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        ImageScanView(vm: vm, onDone: { dismiss() })
                    } label: {
                        optionCard(
                            emoji: "📷",
                            title: "Image Scan (AI)",
                            subtitle: "Identify food from a photo using AI",
                            tint: .purple
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
            .navigationTitle("Add Food")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func optionCard(emoji: String, title: String, subtitle: String, tint: Color) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.14))
                    .frame(width: 52, height: 52)
                Text(emoji)
                    .font(.system(size: 26))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
