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

    // ML state
    @State private var selectedModel: MLModelType = .mobilenet
    @State private var isClassifyingImage: Bool = false
    @State private var mlResult: MLResult? = nil
    @State private var mlErrorMessage: String? = nil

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
        // Temporary placeholder; replaced onAppear with the real environment AppState.
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    heroHeader

                    premiumCard(title: "Manual Entry ✍️", systemImage: "square.and.pencil") {
                        manualEntryContent
                    }

                    premiumCard(title: "Smart Logging ✨", systemImage: "sparkles") {
                        smartLoggingContent
                    }

                    premiumItemsCard
                }
                .padding()
            }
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
                            resetMLState()
                            Task {
                                await classifyCurrentImage()
                            }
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

    private var heroHeader: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.blue.opacity(0.95),
                    Color.blue.opacity(0.55),
                    Color.blue.opacity(0.25)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.white.opacity(0.18))
                .frame(width: 240, height: 240)
                .blur(radius: 12)
                .offset(x: 140, y: -120)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Today 🍽️")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.9))

                        Text("\(appState.log.totalCalories) kcal")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .animation(.easeInOut(duration: 0.25), value: appState.log.totalCalories)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 6) {
                        chip(title: "🎯 Goal", value: "\(appState.goals.dailyCalorieGoal)")
                        chip(title: "⏳ Left", value: "\(caloriesRemaining)")
                    }
                }

                Text(motivationalText)
                    .font(.subheadline)
                    .foregroundStyle(Color.white.opacity(0.85))
                    .animation(.easeInOut(duration: 0.3), value: motivationalText)
            }
            .padding(16)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .shadow(radius: 10, y: 6)
    }

    private func chip(title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.white.opacity(0.85))
            Text(value)
                .font(.caption)
                .bold()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.18))
        .clipShape(Capsule())
    }

    private func premiumCard<Content: View>(
        title: String,
        systemImage: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.blue)

                Text(title)
                    .font(.headline)

                Spacer()
            }

            content()
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var manualEntryContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Food name", text: $foodName)
                .textInputAutocapitalization(.words)

            TextField("Calories", text: $caloriesText)
                .keyboardType(.numberPad)

            Button {
                addTapped()
            } label: {
                HStack {
                    Spacer()
                    Text("Add ✅")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Spacer()
                }
                .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canAdd)
        }
    }

    private var smartLoggingContent: some View {
        VStack(alignment: .leading, spacing: 10) {

            Button {
                barcodeStatusMessage = nil
                showScanner = true
            } label: {
                Label("Scan barcode 📦", systemImage: "barcode.viewfinder")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)
            .disabled(isLookingUpBarcode)

            if isLookingUpBarcode {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Looking up product…")
                        .foregroundStyle(.secondary)
                }
            }

            if let msg = barcodeStatusMessage {
                Text(msg)
                    .font(.subheadline)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(msg.hasPrefix("✅") ? Color.green.opacity(0.12) : Color.red.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(msg.hasPrefix("✅") ? Color.secondary : Color.red)
            }

            Divider().opacity(0.25)

            Text("ML Model")
                .font(.subheadline)
                .fontWeight(.semibold)

            Picker("ML Model", selection: $selectedModel) {
                ForEach(MLModelType.allCases) { model in
                    Text(model.displayName).tag(model)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedModel) { _, _ in
                if appState.selectedFoodImageData != nil {
                    Task {
                        await classifyCurrentImage()
                    }
                }
            }

            PhotosPicker(
                selection: $selectedPhotoItem,
                matching: .images,
                photoLibrary: .shared()
            ) {
                Label("Choose photo 🖼️", systemImage: "photo")
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                Label("Take photo 📷", systemImage: "camera")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)

            if isLoadingPhoto {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Loading image…")
                        .foregroundStyle(.secondary)
                }
            }

            if let msg = photoErrorMessage {
                Text("⚠️ \(msg)")
                    .foregroundStyle(.red)
                    .font(.subheadline)
            }

            if let data = appState.selectedFoodImageData,
               let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                Group {
                    if isClassifyingImage {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("Classifying image with \(selectedModel.displayName)…")
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let result = mlResult {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Prediction Result")
                                .font(.subheadline)
                                .fontWeight(.semibold)

                            resultRow(title: "Label", value: result.label)
                            resultRow(title: "Confidence", value: "\(String(format: "%.2f", result.confidence * 100))%")
                            resultRow(title: "Inference Time", value: "\(String(format: "%.3f", result.inferenceTime)) s")
                            resultRow(title: "Model", value: selectedModel.displayName)
                        }
                        .padding(12)
                        .background(Color.blue.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    if let error = mlErrorMessage {
                        Text("⚠️ \(error)")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                    }
                }

                Button {
                    Task {
                        await classifyCurrentImage()
                    }
                } label: {
                    Label("Run classification again", systemImage: "brain")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .disabled(isClassifyingImage)

                Button(role: .destructive) {
                    appState.selectedFoodImageData = nil
                    selectedPhotoItem = nil
                    resetMLState()
                } label: {
                    Label("Remove photo", systemImage: "trash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
            } else {
                Text("No photo selected yet.")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
        }
    }

    private func resultRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .fontWeight(.semibold)

            Spacer()

            Text(value)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    private var premiumItemsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today’s Items 🧾")
                    .font(.headline)
                Spacer()
                Text("\(appState.log.items.count)")
                    .foregroundStyle(.secondary)
            }

            if appState.log.items.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "tray")
                        .foregroundStyle(.secondary)
                    Text("Nothing logged yet — add your first item ✨")
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            } else {
                VStack(spacing: 10) {
                    ForEach(appState.log.items) { item in
                        HStack {
                            Text(item.name)
                                .font(.system(size: 16, weight: .semibold))

                            Spacer()

                            Text("\(item.calories) kcal")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.10))
                                .clipShape(Capsule())
                        }
                        .padding(.vertical, 2)
                        .contentShape(Rectangle())
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                deleteItem(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }

                    Text("Tip: Swipe left on an item to delete 🗑️")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var caloriesRemaining: Int {
        max(appState.goals.dailyCalorieGoal - appState.log.totalCalories, 0)
    }

    private var progress: Double {
        let goal = appState.goals.dailyCalorieGoal
        guard goal > 0 else { return 0 }
        let ratio = Double(appState.log.totalCalories) / Double(goal)
        return min(max(ratio, 0), 1)
    }

    private var motivationalText: String {
        if caloriesRemaining == 0 {
            return "🎉 Goal reached — nice work."
        } else if progress < 0.33 {
            return "🚀 Great start. Keep going."
        } else if progress < 0.75 {
            return "🔥 You’re on track today."
        } else {
            return "💪 Almost there — finish strong."
        }
    }

    private var canAdd: Bool {
        !foodName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        Int(caloriesText) != nil
    }

    private func addTapped() {
        guard let calories = Int(caloriesText) else { return }
        vm.addFood(name: foodName, calories: calories)
        successHaptic()
        foodName = ""
        caloriesText = ""
    }

    private func deleteItem(_ item: FoodItem) {
        if let index = appState.log.items.firstIndex(where: { $0.id == item.id }) {
            appState.log.items.remove(at: index)
        }
    }

    private func successHaptic() {
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }

    private func resetMLState() {
        mlResult = nil
        mlErrorMessage = nil
        isClassifyingImage = false
    }

    @MainActor
    private func classifyCurrentImage() async {
        mlErrorMessage = nil
        mlResult = nil

        guard let data = appState.selectedFoodImageData,
              let image = UIImage(data: data) else {
            mlErrorMessage = "No valid image available for classification."
            return
        }

        isClassifyingImage = true
        defer { isClassifyingImage = false }

        do {
            let result = try await MLService.shared.classify(
                image: image,
                modelType: selectedModel
            )
            mlResult = result
        } catch {
            mlErrorMessage = error.localizedDescription
        }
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
        mlErrorMessage = nil
        mlResult = nil

        guard let item else { return }

        isLoadingPhoto = true
        defer { isLoadingPhoto = false }

        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                appState.selectedFoodImageData = data
                await classifyCurrentImage()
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
