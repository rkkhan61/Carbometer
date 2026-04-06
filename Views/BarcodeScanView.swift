import SwiftUI

struct BarcodeScanView: View {
    @ObservedObject var vm: LogViewModel

    @State private var showScanner = false
    @State private var hasAutoShownScanner = false
    @State private var isLookingUp = false
    @State private var statusMessage: String? = nil
    @State private var pendingNutrition: ScannedNutrition? = nil
    @State private var showConfirmSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Icon + instruction
                VStack(spacing: 12) {
                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 72, weight: .thin))
                        .foregroundStyle(.green)

                    Text("Point your camera at a product barcode to auto-fill nutrition info.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)

                // Scan button
                Button {
                    statusMessage = nil
                    showScanner = true
                } label: {
                    Label("Scan Barcode 📦", systemImage: "barcode.viewfinder")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(isLookingUp)

                if isLookingUp {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Looking up product…")
                            .foregroundStyle(.secondary)
                    }
                }

                if let msg = statusMessage {
                    Text(msg)
                        .font(.subheadline)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(msg.hasPrefix("✅") ? Color.green.opacity(0.12) : Color.red.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(msg.hasPrefix("✅") ? Color.secondary : Color.red)
                }
            }
            .padding()
        }
        .navigationTitle("Scan Barcode")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            guard !hasAutoShownScanner else { return }
            hasAutoShownScanner = true
            showScanner = true
        }
        .sheet(isPresented: $showScanner) {
            BarcodeScannerView(
                onBarcodeScanned: { code in
                    showScanner = false
                    Task { await handleScannedBarcode(code) }
                },
                onCancel: {
                    showScanner = false
                }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showConfirmSheet) {
            if let nutrition = pendingNutrition {
                ConfirmScannedItemSheet(
                    nutrition: nutrition,
                    onConfirm: { finalCalories, protein, carbs, fat in
                        vm.addFood(
                            name: nutrition.displayName,
                            calories: finalCalories,
                            protein: protein,
                            carbs: carbs,
                            fats: fat
                        )
                        UINotificationFeedbackGenerator().notificationOccurred(.success)
                        statusMessage = "✅ Added: \(nutrition.displayName) (\(finalCalories) kcal)"
                        pendingNutrition = nil
                        showConfirmSheet = false
                    },
                    onCancel: {
                        pendingNutrition = nil
                        showConfirmSheet = false
                    }
                )
            }
        }
    }

    @MainActor
    private func handleScannedBarcode(_ code: String) async {
        isLookingUp = true
        statusMessage = nil
        defer { isLookingUp = false }

        do {
            let product = try await OpenFoodFactsService.shared.fetchProduct(barcode: code)
            let nutrition = try OpenFoodFactsService.shared.nutritionSummary(for: product)
            pendingNutrition = nutrition
            showConfirmSheet = true
        } catch {
            statusMessage = "❌ \(error.localizedDescription)"
        }
    }
}
