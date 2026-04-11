import SwiftUI
import AVFoundation

struct BarcodeScanView: View {
    @ObservedObject var vm: LogViewModel

    @Environment(\.scenePhase) private var scenePhase

    @State private var showScanner = false
    @State private var hasAutoShownScanner = false
    @State private var isLookingUp = false
    @State private var statusMessage: String? = nil
    @State private var pendingNutrition: ScannedNutrition? = nil
    @State private var showConfirmSheet = false
    @State private var cameraPermission: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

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

                // Scan button — replaced by permission fallback when access is denied
                if cameraPermission == .denied || cameraPermission == .restricted {
                    CameraPermissionView(
                        reason: "Carbometer needs camera access to scan product barcodes."
                    )
                } else {
                    Button {
                        statusMessage = nil
                        requestCameraAndScan()
                    } label: {
                        Label("Scan Barcode 📦", systemImage: "barcode.viewfinder")
                            .font(.system(size: 16, weight: .semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(isLookingUp)
                }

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
            cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
            guard !hasAutoShownScanner else { return }
            hasAutoShownScanner = true
            requestCameraAndScan()
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Re-read permission whenever the app returns to the foreground
            // so the UI updates immediately if the user enabled access in Settings.
            if newPhase == .active {
                cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
            }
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

    // MARK: - Camera Permission

    @MainActor
    private func requestCameraAndScan() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showScanner = true
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
                if granted { showScanner = true }
            }
        case .denied, .restricted:
            cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
        @unknown default:
            showScanner = true
        }
    }

    // MARK: - Barcode Handling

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
