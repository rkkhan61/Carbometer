import SwiftUI
import PhotosUI
import UIKit

struct LogView: View {
    @EnvironmentObject private var appState: AppState
    @StateObject private var vm: LogViewModel

    @State private var foodName: String = ""
    @State private var caloriesText: String = ""

    // Photo library picker
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isLoadingPhoto: Bool = false
    @State private var photoErrorMessage: String? = nil

    // Sheets
    @State private var showCamera: Bool = false
    @State private var showScanner: Bool = false

    // Barcode lookup UI state
    @State private var isLookingUpBarcode: Bool = false
    @State private var barcodeStatusMessage: String? = nil

    // Confirm sheet state
    @State private var pendingNutrition: ScannedNutrition? = nil
    @State private var showConfirmSheet: Bool = false

    init() {
        _vm = StateObject(wrappedValue: LogViewModel(appState: AppState()))
        // Temporary placeholder; we replace it onAppear with the real environment AppState.
    }

    var body: some View {
        NavigationStack {
            List {
                totalHeaderSection

                Section {
                    manualEntryCard
                }

                Section {
                    smartLoggingCard
                }

                Section("Today’s Items") {
                    if appState.log.items.isEmpty {
                        Text("Nothing logged yet.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(appState.log.items) { item in
                            HStack {
                                Text(item.name)
                                Spacer()
                                Text("\(item.calories)")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onDelete(perform: vm.delete)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Log")
            .onAppear {
                vm.appState = appState
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                Task { await loadSelectedPhoto(newItem) }
            }
            .sheet(isPresented: $showCamera) {
                ImagePicker(
                    source: .camera,
                    onImagePicked: { image in
                        if let data = image.jpegData(compressionQuality: 0.9) {
                            appState.selectedFoodImageData = data
                        }
                        showCamera = false
                    },
                    onCancel: {
                        showCamera = false
                    }
                )
                .ignoresSafeArea()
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
                        onConfirm: { finalCalories in
                            vm.addFood(name: nutrition.displayName, calories: finalCalories)
                            successHaptic()
                            barcodeStatusMessage = "✅ Added: \(nutrition.displayName) (\(finalCalories) kcal)"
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
    }

    // MARK: - Sections / Cards

    private var totalHeaderSection: some View {
        Section {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total today")
                        .font(.headline)
                    Text("Keep logging to hit your goal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(appState.log.totalCalories) kcal")
                    .font(.title3)
                    .bold()
            }
            .padding(.vertical, 6)
        }
    }

    private var manualEntryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Manual Entry", systemImage: "square.and.pencil")
                .font(.headline)

            TextField("Food name", text: $foodName)

            TextField("Calories", text: $caloriesText)
                .keyboardType(.numberPad)

            Button {
                addTapped()
            } label: {
                HStack {
                    Spacer()
                    Text("Add")
                        .bold()
                    Spacer()
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canAdd)
        }
        .padding(.vertical, 6)
    }

    private var smartLoggingCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Smart Logging", systemImage: "sparkles")
                .font(.headline)

            Button {
                barcodeStatusMessage = nil
                showScanner = true
            } label: {
                Label("Scan barcode", systemImage: "barcode.viewfinder")
            }
            .buttonStyle(.bordered)
            .disabled(isLookingUpBarcode)

            if isLookingUpBarcode {
                HStack {
                    ProgressView()
                    Text("Looking up product…")
                        .foregroundStyle(.secondary)
                }
            }

            if let msg = barcodeStatusMessage {
                Text(msg)
                    .foregroundStyle(msg.hasPrefix("✅") ? Color.secondary : Color.red)
            }

            PhotosPicker(
                selection: $selectedPhotoItem,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("Choose photo", systemImage: "photo")
            }
            .buttonStyle(.bordered)

            Button {
                photoErrorMessage = nil
                if UIImagePickerController.isSourceTypeAvailable(.camera) {
                    showCamera = true
                } else {
                    photoErrorMessage = "Camera isn’t available on this device/simulator."
                }
            } label: {
                Label("Take photo", systemImage: "camera")
            }
            .buttonStyle(.bordered)

            if isLoadingPhoto {
                HStack {
                    ProgressView()
                    Text("Loading image…")
                        .foregroundStyle(.secondary)
                }
            }

            if let msg = photoErrorMessage {
                Text(msg)
                    .foregroundStyle(.red)
            }

            if let data = appState.selectedFoodImageData,
               let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                Button(role: .destructive) {
                    appState.selectedFoodImageData = nil
                    selectedPhotoItem = nil
                } label: {
                    Label("Remove photo", systemImage: "trash")
                }
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: - Logic

    private var canAdd: Bool {
        !foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Int(caloriesText) != nil
    }

    private func addTapped() {
        guard let calories = Int(caloriesText) else { return }
        vm.addFood(name: foodName, calories: calories)
        foodName = ""
        caloriesText = ""
    }

    private func successHaptic() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    @MainActor
    private func handleScannedBarcode(_ code: String) async {
        isLookingUpBarcode = true
        barcodeStatusMessage = nil
        defer { isLookingUpBarcode = false }

        do {
            let product = try await OpenFoodFactsService.shared.fetchProduct(barcode: code)
            let nutrition = try OpenFoodFactsService.shared.nutritionSummary(for: product)

            pendingNutrition = nutrition
            showConfirmSheet = true
        } catch {
            barcodeStatusMessage = "❌ \(error.localizedDescription)"
        }
    }

    @MainActor
    private func loadSelectedPhoto(_ item: PhotosPickerItem?) async {
        photoErrorMessage = nil
        guard let item else { return }

        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                appState.selectedFoodImageData = data
            } else {
                photoErrorMessage = "Couldn’t load that image. Please try a different one."
            }
        } catch {
            photoErrorMessage = "Failed to load image: \(error.localizedDescription)"
        }
    }
}

#Preview {
    ContentView()
}
