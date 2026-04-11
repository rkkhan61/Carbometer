import SwiftUI
import PhotosUI
import AVFoundation

// MARK: - ImageScanView

struct ImageScanView: View {
    @ObservedObject var vm: LogViewModel
    @EnvironmentObject private var appState: AppState
    @Environment(\.scenePhase) private var scenePhase

    // Photo
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isLoadingPhoto = false
    @State private var photoErrorMessage: String? = nil

    // ML
    @State private var selectedModel: MLModelType = .mobilenet
    @State private var isClassifyingImage = false
    @State private var mlResult: MLResult? = nil
    @State private var mlErrorMessage: String? = nil
    @State private var classifyTask: Task<Void, Never>? = nil
    @State private var cachedMobileNetResult: MLResult? = nil
    @State private var cachedResNetResult: MLResult? = nil

    // Comparison
    @State private var isComparingModels = false
    @State private var comparisonResult: MLComparisonResult? = nil
    @State private var isComparisonExpanded = false

    private let confidenceThreshold: Double = 0.50

    // Sheet routing — one enum drives all presented sheets
    private enum ScanSheet: Identifiable {
        case camera
        case manualLog(prefillName: String?, notice: String?)
        var id: String {
            switch self {
            case .camera: return "camera"
            case .manualLog: return "manualLog"
            }
        }
    }
    @State private var activeSheet: ScanSheet? = nil
    @State private var cameraPermission: AVAuthorizationStatus = AVCaptureDevice.authorizationStatus(for: .video)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                modelPickerSection

                if let data = appState.selectedFoodImageData,
                   let uiImage = UIImage(data: data) {

                    imageHeroSection(uiImage)

                    if isLoadingPhoto || isClassifyingImage {
                        loadingIndicator(isLoadingPhoto
                            ? "Loading image…"
                            : "Classifying with \(selectedModel.displayName)…")
                    }

                    if let result = mlResult {
                        predictionCard(result)
                        logFoodButton(result)
                        correctionButton
                    }

                    if let error = mlErrorMessage {
                        inlineErrorView(error)
                    }

                    modelComparisonToggleButton

                    if isComparisonExpanded, let comparison = comparisonResult {
                        comparisonSection(comparison)
                            .transition(.asymmetric(
                                insertion: .opacity.combined(with: .scale(scale: 0.98, anchor: .top)),
                                removal: .opacity
                            ))
                    }

                    photoSecondaryActions

                } else {
                    noPhotoSection
                }

                if let msg = photoErrorMessage {
                    inlineErrorView(msg)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 36)
        }
        .navigationTitle("AI Food Scan")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.easeInOut(duration: 0.22), value: isComparisonExpanded)
        .onChange(of: selectedPhotoItem) { _, newItem in
            classifyTask?.cancel()
            Task { await loadSelectedPhoto(newItem) }
        }
        .onDisappear {
            clearScanSession()
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
            }
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .camera:
                ImagePicker(
                    source: .camera,
                    onImagePicked: { image in
                        if let data = image.jpegData(compressionQuality: 0.9) {
                            appState.selectedFoodImageData = data
                            resetMLState()
                            Task { await classifyCurrentImage() }
                        }
                        activeSheet = nil
                    },
                    onCancel: { activeSheet = nil }
                )
                .ignoresSafeArea()

            case .manualLog(let prefillName, let notice):
                NavigationStack {
                    ManualLogView(vm: vm, initialFoodName: prefillName, notice: notice)
                }
            }
        }
    }

    // MARK: - Model Picker

    private var modelPickerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("AI MODEL")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(.secondary)
                .tracking(1.2)

            Picker("ML Model", selection: $selectedModel) {
                ForEach(MLModelType.allCases) { model in
                    Text(model.displayName).tag(model)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedModel) { _, newModel in
                guard appState.selectedFoodImageData != nil else { return }

                mlErrorMessage = nil
                comparisonResult = nil
                isComparisonExpanded = false
                classifyTask?.cancel()

                if let cached = cachedResult(for: newModel) {
                    mlResult = cached
                } else {
                    classifyTask = Task {
                        await classifyCurrentImage()
                    }
                }
            }
        }
    }

    // MARK: - No Photo State

    private var noPhotoSection: some View {
        VStack(spacing: 14) {
            VStack(spacing: 10) {
                Text("🍽️")
                    .font(.system(size: 52))
                Text("No Photo Selected")
                    .font(.headline)
                    .fontWeight(.semibold)
                Text("Take a photo or choose one from your library to identify food with AI.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 36)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 20))

            photoPickerPrimaryButton

            if cameraPermission == .denied || cameraPermission == .restricted {
                CameraPermissionView(reason: "Carbometer needs camera access to take food photos.")
            } else {
                takePhotoPrimaryButton
            }
        }
    }

    private var photoPickerPrimaryButton: some View {
        PhotosPicker(
            selection: $selectedPhotoItem,
            matching: .images,
            photoLibrary: .shared()
        ) {
            HStack(spacing: 8) {
                Text("🖼️").font(.system(size: 17))
                Text("Choose Photo")
                    .font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.accentColor.opacity(0.12))
            .foregroundStyle(Color.accentColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    private var takePhotoPrimaryButton: some View {
        Button { openCamera() } label: {
            HStack(spacing: 8) {
                Text("📷").font(.system(size: 17))
                Text("Take Photo")
                    .font(.system(size: 16, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.accentColor.opacity(0.12))
            .foregroundStyle(Color.accentColor)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Hero Image

    /// Uses a Color.clear container with overlay so the image is constrained
    /// to exactly 280 pt height regardless of its native aspect ratio, with no
    /// layout overflow or scroll glitches.
    private func imageHeroSection(_ uiImage: UIImage) -> some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: 280)
            .overlay(
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            )
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.18), radius: 14, x: 0, y: 6)
    }

    // MARK: - Loading / Error

    private func loadingIndicator(_ message: String) -> some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small)
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 2)
    }

    private func inlineErrorView(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("⚠️")
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.orange.opacity(0.11))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Prediction Card

    private func predictionCard(_ result: MLResult) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("AI PREDICTION")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(.secondary)
                        .tracking(1.2)
                    Text(result.label)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                }
                Spacer()
                confidenceBadge(for: result.confidence)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Confidence")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Text(percentString(result.confidence))
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .monospacedDigit()
                }
                ProgressView(value: result.confidence)
                    .tint(confidenceTint(for: result.confidence))
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 10) {
                    Text("⚠️")
                    Text(warning)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                }
                .padding(12)
                .background(Color.orange.opacity(0.11))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            Divider()

            VStack(spacing: 10) {
                detailRow(emoji: "🧠", label: "Model",            value: selectedModel.displayName)
                detailRow(emoji: "📊", label: "Confidence Level", value: confidenceLabel(for: result.confidence))
                detailRow(emoji: "⚡️", label: "Inference Time",  value: timeString(result.inferenceTime))
            }
        }
        .padding(18)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.07), radius: 10, x: 0, y: 4)
    }

    // MARK: - Log Food Button

    private func logFoodButton(_ result: MLResult) -> some View {
        let meetsThreshold = result.confidence >= confidenceThreshold
        return Button {
            activeSheet = .manualLog(
                prefillName: meetsThreshold ? result.label : nil,
                notice: meetsThreshold ? nil : "The food couldn't be identified confidently. Please enter it manually."
            )
        } label: {
            HStack(spacing: 12) {
                Text("➕").font(.system(size: 20))
                VStack(alignment: .leading, spacing: 2) {
                    Text("Log Food")
                        .font(.system(size: 16, weight: .bold))
                    Text(meetsThreshold ? result.label : "Couldn't identify item, please log manually")
                        .font(.caption)
                        .opacity(0.85)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .opacity(0.75)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [Color.green, Color.green.opacity(0.78)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: Color.green.opacity(0.32), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Correction Button

    private var correctionButton: some View {
        Button { activeSheet = .manualLog(prefillName: nil, notice: nil) } label: {
            Text("Not right? 🔍 Search manually")
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(.regularMaterial)
                .foregroundStyle(.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }

    // MARK: - Model Comparison Toggle

    private var modelComparisonToggleButton: some View {
        Button {
            Task { await toggleComparison() }
        } label: {
            HStack(spacing: 10) {
                if isComparingModels {
                    ProgressView().controlSize(.small)
                } else {
                    Text("📊").font(.system(size: 16))
                }
                Text("Model Comparison")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .rotationEffect(.degrees(isComparisonExpanded ? 180 : 0))
                    .animation(.easeInOut(duration: 0.22), value: isComparisonExpanded)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.regularMaterial)
            .foregroundStyle(.primary)
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isClassifyingImage || isComparingModels)
    }

    // MARK: - Comparison Section

    @ViewBuilder
    private func comparisonSection(_ comparison: MLComparisonResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("MODEL COMPARISON")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                Text(comparisonSummary(comparison))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    comparisonBadge(
                        emoji: comparison.modelsAgree ? "✅" : "⚠️",
                        title: comparison.modelsAgree ? "Same label" : "Different labels",
                        tint: comparison.modelsAgree ? .green : .orange
                    )
                    if let fastest = comparison.fastestModel {
                        comparisonBadge(emoji: "⚡️", title: "Fastest: \(fastest.displayName)", tint: .blue)
                    }
                    if let mostConfident = comparison.mostConfidentModel {
                        comparisonBadge(emoji: "🏆", title: "Best: \(mostConfident.displayName)", tint: .purple)
                    }
                }
            }

            VStack(spacing: 10) {
                if let mobilenet = comparison.mobilenetResult {
                    comparisonModelCard(
                        model: .mobilenet, result: mobilenet,
                        isFastest: comparison.fastestModel == .mobilenet,
                        isMostConfident: comparison.mostConfidentModel == .mobilenet
                    )
                }
                if let resnet = comparison.resnetResult {
                    comparisonModelCard(
                        model: .resnet, result: resnet,
                        isFastest: comparison.fastestModel == .resnet,
                        isMostConfident: comparison.mostConfidentModel == .resnet
                    )
                }
            }
        }
        .padding(16)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func comparisonModelCard(
        model: MLModelType,
        result: MLResult,
        isFastest: Bool,
        isMostConfident: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.displayName)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(result.label)
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                Spacer()
                HStack(spacing: 5) {
                    if isFastest    { miniBadge(emoji: "⚡️", title: "Fastest", tint: .blue) }
                    if isMostConfident { miniBadge(emoji: "🏆", title: "Best",  tint: .purple) }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("Confidence")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(percentString(result.confidence))
                        .font(.caption)
                        .fontWeight(.bold)
                        .monospacedDigit()
                }
                ProgressView(value: result.confidence)
                    .tint(confidenceTint(for: result.confidence))
            }

            HStack(spacing: 14) {
                HStack(spacing: 4) {
                    Text("📊").font(.caption2)
                    Text(confidenceLabel(for: result.confidence))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Text("⚡️").font(.caption2)
                    Text(timeString(result.inferenceTime))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 8) {
                    Text("⚠️").font(.caption)
                    Text(warning)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(Color.orange.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(Color(.systemBackground).opacity(0.55))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: - Secondary Photo Actions

    private var photoSecondaryActions: some View {
        VStack(spacing: 10) {
            Divider().padding(.vertical, 2)

            PhotosPicker(
                selection: $selectedPhotoItem,
                matching: .images,
                photoLibrary: .shared()
            ) {
                HStack(spacing: 8) {
                    Text("🖼️").font(.system(size: 16))
                    Text("Choose Different Photo")
                        .font(.system(size: 15, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(.regularMaterial)
                .foregroundStyle(.primary)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            if cameraPermission == .denied || cameraPermission == .restricted {
                CameraPermissionView(reason: "Carbometer needs camera access to take food photos.")
            } else {
                Button { openCamera() } label: {
                    HStack(spacing: 8) {
                        Text("📷").font(.system(size: 16))
                        Text("Take New Photo")
                            .font(.system(size: 15, weight: .medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.regularMaterial)
                    .foregroundStyle(.primary)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
            }

            Button(role: .destructive) {
                appState.selectedFoodImageData = nil
                selectedPhotoItem = nil
                resetMLState()
            } label: {
                HStack(spacing: 8) {
                    Text("🗑️").font(.system(size: 16))
                    Text("Remove Photo")
                        .font(.system(size: 15, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red.opacity(0.09))
                .foregroundStyle(.red)
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: - Badge Helpers

    private func confidenceBadge(for confidence: Double) -> some View {
        Text(confidenceLabel(for: confidence))
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(confidenceTint(for: confidence).opacity(0.14))
            .foregroundStyle(confidenceTint(for: confidence))
            .clipShape(Capsule())
    }

    private func comparisonBadge(emoji: String, title: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Text(emoji).font(.caption)
            Text(title).font(.caption).fontWeight(.medium)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.12))
        .foregroundStyle(tint)
        .clipShape(Capsule())
    }

    private func miniBadge(emoji: String, title: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(emoji).font(.caption2)
            Text(title).font(.caption2).fontWeight(.semibold)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(tint.opacity(0.12))
        .foregroundStyle(tint)
        .clipShape(Capsule())
    }

    private func detailRow(emoji: String, label: String, value: String) -> some View {
        HStack {
            HStack(spacing: 6) {
                Text(emoji).font(.subheadline)
                Text(label).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
    }

    // MARK: - Formatters

    private func percentString(_ v: Double) -> String { String(format: "%.2f%%", v * 100) }
    private func timeString(_ v: Double) -> String    { String(format: "%.3f s", v) }

    private func confidenceLabel(for c: Double) -> String {
        switch c {
        case 0.85...:      return "🟢 High"
        case 0.50..<0.85:  return "🟡 Moderate"
        default:           return "🔴 Low"
        }
    }

    private func confidenceTint(for c: Double) -> Color {
        switch c {
        case 0.85...:     return .green
        case 0.60..<0.85: return .orange
        default:          return .red
        }
    }

    private func lowConfidenceMessage(for c: Double) -> String? {
        guard c < 0.60 else { return nil }
        return "This prediction is uncertain. Try another photo with better lighting, framing, or a clearer view of the food."
    }

    private func comparisonSummary(_ r: MLComparisonResult) -> String {
        [
            r.modelsAgree ? "Both models predicted the same label." : "The models predicted different labels.",
            r.fastestModel.map { "\($0.displayName) was faster." } ?? "",
            r.mostConfidentModel.map { "\($0.displayName) had the highest confidence." } ?? ""
        ]
        .filter { !$0.isEmpty }
        .joined(separator: " ")
    }

    // MARK: - Helpers

    @MainActor
    private func openCamera() {
        photoErrorMessage = nil
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            photoErrorMessage = "Camera isn't available on this device/simulator."
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            activeSheet = .camera
        case .notDetermined:
            Task {
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
                if granted { activeSheet = .camera }
            }
        case .denied, .restricted:
            cameraPermission = AVCaptureDevice.authorizationStatus(for: .video)
        @unknown default:
            activeSheet = .camera
        }
    }

    // MARK: - State

    private func resetMLState() {
        classifyTask?.cancel()
        mlResult = nil
        mlErrorMessage = nil
        comparisonResult = nil
        isClassifyingImage = false
        isComparingModels = false
        isComparisonExpanded = false
        cachedMobileNetResult = nil
        cachedResNetResult = nil
    }
    
    private func clearScanSession() {
        classifyTask?.cancel()
        selectedPhotoItem = nil
        appState.selectedFoodImageData = nil
        photoErrorMessage = nil
        resetMLState()
    }
    
    private func cachedResult(for model: MLModelType) -> MLResult? {
        switch model {
        case .mobilenet:
            return cachedMobileNetResult
        case .resnet:
            return cachedResNetResult
        }
    }

    // MARK: - Async Tasks

    @MainActor
    private func classifyCurrentImage() async {
        guard !Task.isCancelled else { return }

        mlErrorMessage = nil

        guard let data = appState.selectedFoodImageData,
              let image = UIImage(data: data) else {
            mlResult = nil
            mlErrorMessage = "No valid image available for classification."
            return
        }

        if let cached = cachedResult(for: selectedModel) {
            mlResult = cached
            return
        }

        isClassifyingImage = true
        defer { isClassifyingImage = false }

        do {
            let result = try MLService.shared.classify(image: image, modelType: selectedModel)
            guard !Task.isCancelled else { return }

            switch selectedModel {
            case .mobilenet:
                cachedMobileNetResult = result
            case .resnet:
                cachedResNetResult = result
            }

            mlResult = result
        } catch {
            guard !Task.isCancelled else { return }
            mlErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func toggleComparison() async {
        if isComparisonExpanded {
            withAnimation(.easeInOut(duration: 0.22)) { isComparisonExpanded = false }
            return
        }
        if comparisonResult != nil {
            withAnimation(.easeInOut(duration: 0.22)) { isComparisonExpanded = true }
            return
        }
        await compareCurrentImage()
    }

    @MainActor
    private func compareCurrentImage() async {
        mlErrorMessage = nil
        guard let data = appState.selectedFoodImageData, let image = UIImage(data: data) else {
            mlErrorMessage = "No valid image available for comparison."
            return
        }
        isComparingModels = true
        defer { isComparingModels = false }
        do {
            comparisonResult = try MLService.shared.compareModels(image: image)
            withAnimation(.easeInOut(duration: 0.22)) { isComparisonExpanded = true }
        } catch {
            mlErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func loadSelectedPhoto(_ item: PhotosPickerItem?) async {
        photoErrorMessage = nil
        mlErrorMessage = nil
        mlResult = nil
        comparisonResult = nil
        isComparisonExpanded = false
        guard let item else { return }
        isLoadingPhoto = true
        defer { isLoadingPhoto = false }
        do {
            if let data = try await item.loadTransferable(type: Data.self) {
                appState.selectedFoodImageData = data
                await classifyCurrentImage()
            } else {
                photoErrorMessage = "Couldn't load that image. Please try a different one."
            }
        } catch {
            photoErrorMessage = "Failed to load image: \(error.localizedDescription)"
        }
    }
}
