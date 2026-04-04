import SwiftUI
import PhotosUI

struct ImageScanView: View {
    @ObservedObject var vm: LogViewModel
    @EnvironmentObject private var appState: AppState

    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isLoadingPhoto = false
    @State private var photoErrorMessage: String? = nil

    @State private var selectedModel: MLModelType = .mobilenet
    @State private var isClassifyingImage = false
    @State private var mlResult: MLResult? = nil
    @State private var mlErrorMessage: String? = nil

    @State private var isComparingModels = false
    @State private var comparisonResult: MLComparisonResult? = nil
    @State private var isComparisonExpanded = false

    @State private var showCamera = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                modelPickerSection
                photoActionsSection

                if let data = appState.selectedFoodImageData,
                   let uiImage = UIImage(data: data) {
                    imageAndResultsSection(uiImage)
                } else {
                    noPhotoPlaceholder
                }
            }
            .padding()
        }
        .navigationTitle("Image Scan (AI)")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.easeInOut(duration: 0.22), value: isComparisonExpanded)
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
                        Task { await classifyCurrentImage() }
                    }
                    showCamera = false
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
    }

    // MARK: - Sub-sections

    private var modelPickerSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Model")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Picker("ML Model", selection: $selectedModel) {
                ForEach(MLModelType.allCases) { model in
                    Text(model.displayName).tag(model)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedModel) { _, _ in
                if appState.selectedFoodImageData != nil {
                    Task { await classifyCurrentImage() }
                }
            }
        }
    }

    private var photoActionsSection: some View {
        VStack(spacing: 8) {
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
                    photoErrorMessage = "Camera isn't available on this device/simulator."
                }
            } label: {
                Label("Take photo 📷", systemImage: "camera")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.bordered)

            if isLoadingPhoto {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Loading image…").foregroundStyle(.secondary)
                }
            }

            if let msg = photoErrorMessage {
                Text("⚠️ \(msg)").foregroundStyle(.red).font(.subheadline)
            }
        }
    }

    private var noPhotoPlaceholder: some View {
        HStack(spacing: 10) {
            Image(systemName: "photo.on.rectangle.angled")
                .foregroundStyle(.secondary)
            Text("No photo selected yet.")
                .foregroundStyle(.secondary)
                .font(.subheadline)
        }
        .padding(.vertical, 6)
    }

    @ViewBuilder
    private func imageAndResultsSection(_ uiImage: UIImage) -> some View {
        Image(uiImage: uiImage)
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 220)
            .clipShape(RoundedRectangle(cornerRadius: 14))

        if isClassifyingImage {
            HStack(spacing: 10) {
                ProgressView()
                Text("Classifying with \(selectedModel.displayName)…")
                    .foregroundStyle(.secondary)
            }
        }

        if let result = mlResult {
            singlePredictionCard(result)

            // Log this prediction directly from the AI result
            NavigationLink {
                ManualLogView(vm: vm, initialFoodName: result.label)
            } label: {
                Label("Log \"\(result.label)\"", systemImage: "plus.circle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderedProminent)
            .tint(.green)
        }

        if let error = mlErrorMessage {
            Text("⚠️ \(error)").foregroundStyle(.red).font(.subheadline)
        }

        modelComparisonToggleButton

        if isComparisonExpanded, let comparison = comparisonResult {
            comparisonSection(comparison)
                .padding(.top, 6)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.98, anchor: .top)),
                    removal: .opacity
                ))
        }

        Button {
            Task { await classifyCurrentImage() }
        } label: {
            Label("Run AI prediction again", systemImage: "brain")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .disabled(isClassifyingImage || isComparingModels)

        Button(role: .destructive) {
            appState.selectedFoodImageData = nil
            selectedPhotoItem = nil
            resetMLState()
        } label: {
            Label("Remove photo", systemImage: "trash")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
    }

    // MARK: - ML UI

    private var modelComparisonToggleButton: some View {
        Button {
            Task { await toggleComparison() }
        } label: {
            HStack(spacing: 10) {
                if isComparingModels {
                    ProgressView().controlSize(.small)
                } else {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 15, weight: .semibold))
                }
                Text("Model comparison").fontWeight(.semibold)
                Spacer()
                Image(systemName: "chevron.down")
                    .font(.system(size: 13, weight: .semibold))
                    .rotationEffect(.degrees(isComparisonExpanded ? 180 : 0))
                    .animation(.easeInOut(duration: 0.22), value: isComparisonExpanded)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.borderedProminent)
        .disabled(isClassifyingImage || isComparingModels)
    }

    private func singlePredictionCard(_ result: MLResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Prediction Result")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    Text(result.label)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                }
                Spacer()
                confidenceBadge(for: result.confidence)
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Confidence").font(.subheadline).fontWeight(.semibold)
                    Spacer()
                    Text(percentString(result.confidence)).font(.subheadline).fontWeight(.bold)
                }
                ProgressView(value: result.confidence).tint(confidenceTint(for: result.confidence))
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text(warning).font(.subheadline).foregroundStyle(.primary)
                }
                .padding(10)
                .background(Color.orange.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            VStack(spacing: 8) {
                resultRow(title: "Model:", value: selectedModel.displayName)
                resultRow(title: "Confidence Level:", value: confidenceLabel(for: result.confidence))
                resultRow(title: "Inference Time:", value: timeString(result.inferenceTime))
            }
        }
        .padding(14)
        .background(Color.blue.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func comparisonSection(_ comparison: MLComparisonResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Model Comparison").font(.headline)
            Text(comparisonSummary(comparison)).font(.subheadline).foregroundStyle(.secondary)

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

            HStack(spacing: 8) {
                comparisonBadge(
                    title: comparison.modelsAgree ? "Same label" : "Different labels",
                    systemImage: comparison.modelsAgree ? "checkmark.circle.fill" : "exclamationmark.triangle.fill",
                    tint: comparison.modelsAgree ? .green : .orange
                )
                if let fastest = comparison.fastestModel {
                    comparisonBadge(title: "Fastest: \(fastest.displayName)", systemImage: "bolt.fill", tint: .blue)
                }
                if let mostConfident = comparison.mostConfidentModel {
                    comparisonBadge(title: "Highest confidence: \(mostConfident.displayName)", systemImage: "star.fill", tint: .purple)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Color.orange.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private func comparisonModelCard(
        model: MLModelType,
        result: MLResult,
        isFastest: Bool,
        isMostConfident: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.displayName).font(.subheadline).fontWeight(.bold)
                    Text(result.label).font(.title3).fontWeight(.semibold)
                }
                Spacer()
                HStack(spacing: 6) {
                    if isFastest { miniBadge(title: "Fastest", tint: .blue) }
                    if isMostConfident { miniBadge(title: "Highest confidence", tint: .purple) }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Confidence").font(.subheadline).fontWeight(.semibold)
                    Spacer()
                    Text(percentString(result.confidence)).font(.subheadline).fontWeight(.bold)
                }
                ProgressView(value: result.confidence).tint(confidenceTint(for: result.confidence))
            }

            VStack(spacing: 8) {
                resultRow(title: "Confidence Level:", value: confidenceLabel(for: result.confidence))
                resultRow(title: "Inference Time:", value: timeString(result.inferenceTime))
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text(warning).font(.caption)
                }
                .padding(8)
                .background(Color.orange.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Badge / row helpers

    private func confidenceBadge(for confidence: Double) -> some View {
        Text(confidenceLabel(for: confidence))
            .font(.caption).fontWeight(.bold)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(confidenceTint(for: confidence).opacity(0.14))
            .foregroundStyle(confidenceTint(for: confidence))
            .clipShape(Capsule())
    }

    private func comparisonBadge(title: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(.caption)
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(tint.opacity(0.14))
        .foregroundStyle(tint)
        .clipShape(Capsule())
    }

    private func miniBadge(title: String, tint: Color) -> some View {
        Text(title)
            .font(.caption2).fontWeight(.semibold)
            .padding(.horizontal, 8).padding(.vertical, 5)
            .background(tint.opacity(0.12))
            .foregroundStyle(tint)
            .clipShape(Capsule())
    }

    private func resultRow(title: String, value: String) -> some View {
        HStack {
            Text(title).fontWeight(.semibold)
            Spacer()
            Text(value).multilineTextAlignment(.trailing).foregroundStyle(.secondary)
        }
        .font(.subheadline)
    }

    // MARK: - Formatters

    private func percentString(_ v: Double) -> String { "\(String(format: "%.2f", v * 100))%" }
    private func timeString(_ v: Double) -> String { "\(String(format: "%.3f", v)) s" }

    private func confidenceLabel(for c: Double) -> String {
        switch c {
        case 0.85...: return "🟢 High"
        case 0.50..<0.85: return "🟡 Moderate"
        default: return "🔴 Low"
        }
    }

    private func confidenceTint(for c: Double) -> Color {
        switch c {
        case 0.85...: return .green
        case 0.60..<0.85: return .orange
        default: return .red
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

    // MARK: - State

    private func resetMLState() {
        mlResult = nil
        mlErrorMessage = nil
        comparisonResult = nil
        isClassifyingImage = false
        isComparingModels = false
        isComparisonExpanded = false
    }

    // MARK: - Async

    @MainActor
    private func classifyCurrentImage() async {
        mlErrorMessage = nil
        mlResult = nil
        guard let data = appState.selectedFoodImageData, let image = UIImage(data: data) else {
            mlErrorMessage = "No valid image available for classification."
            return
        }
        isClassifyingImage = true
        defer { isClassifyingImage = false }
        do {
            mlResult = try MLService.shared.classify(image: image, modelType: selectedModel)
        } catch {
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
