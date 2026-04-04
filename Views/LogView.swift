import SwiftUI
import PhotosUI
import UIKit

struct LogView: View {
    private enum ManualField: Hashable {
        case name
        case calories
        case protein
        case carbs
        case fats
    }

    @EnvironmentObject private var appState: AppState
    @StateObject private var vm: LogViewModel
    @FocusState private var focusedManualField: ManualField?

    @State private var foodName: String = ""
    @State private var caloriesText: String = ""
    @State private var proteinText: String = ""
    @State private var carbsText: String = ""
    @State private var fatsText: String = ""

    // Food-101 autocomplete
    @State private var suggestions: [Food101Entry] = []
    @State private var selectedFood101: Food101Entry? = nil
    @State private var selectedPortion: PortionSize = .medium

    // Photo library picker
    @State private var selectedPhotoItem: PhotosPickerItem? = nil
    @State private var isLoadingPhoto: Bool = false
    @State private var photoErrorMessage: String? = nil

    // Single-model ML state
    @State private var selectedModel: MLModelType = .mobilenet
    @State private var isClassifyingImage: Bool = false
    @State private var mlResult: MLResult? = nil
    @State private var mlErrorMessage: String? = nil

    // Comparison state
    @State private var isComparingModels: Bool = false
    @State private var comparisonResult: MLComparisonResult? = nil
    @State private var isComparisonExpanded: Bool = false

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
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture {
                hideKeyboard()
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                }
            }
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

            // Food name field + autocomplete suggestions
            VStack(alignment: .leading, spacing: 0) {
                TextField("Food name", text: $foodName)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.next)
                    .focused($focusedManualField, equals: .name)
                    .onSubmit {
                        focusedManualField = .calories
                    }
                    .onChange(of: foodName) { _, newValue in
                        let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                        // Clear selection if the user has edited away from the chosen label
                        if let sel = selectedFood101, sel.label != trimmed {
                            selectedFood101 = nil
                        }
                        suggestions = selectedFood101 == nil
                            ? Food101Service.shared.search(query: trimmed)
                            : []
                    }

                if !suggestions.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(suggestions.enumerated()), id: \.element.id) { index, entry in
                            Button {
                                applySuggestion(entry)
                            } label: {
                                Text(entry.label)
                                    .font(.subheadline)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 9)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.primary)

                            if index < suggestions.count - 1 {
                                Divider().padding(.leading, 12)
                            }
                        }
                    }
                    .background(.regularMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
                    .padding(.top, 4)
                }
            }

            // Portion selector — only shown when a Food-101 item is selected
            if let food = selectedFood101 {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("Portion — \(food.label)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button {
                            selectedFood101 = nil
                            suggestions = []
                        } label: {
                            Text("Clear")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                        .buttonStyle(.plain)
                    }

                    Picker("Portion", selection: $selectedPortion) {
                        ForEach(PortionSize.allCases) { portion in
                            Text(portion.rawValue).tag(portion)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: selectedPortion) { _, newPortion in
                        applyNutrition(from: food, portion: newPortion)
                    }
                }
            }

            TextField("Calories", text: $caloriesText)
                .keyboardType(.numberPad)
                .focused($focusedManualField, equals: .calories)

            HStack(spacing: 10) {
                TextField("Protein 💪", text: $proteinText)
                    .keyboardType(.decimalPad)
                    .focused($focusedManualField, equals: .protein)

                TextField("Carbs 🍞", text: $carbsText)
                    .keyboardType(.decimalPad)
                    .focused($focusedManualField, equals: .carbs)

                TextField("Fats 🥑", text: $fatsText)
                    .keyboardType(.decimalPad)
                    .focused($focusedManualField, equals: .fats)
            }

            Text("Macros are optional — leave blank to save as 0g.")
                .font(.caption)
                .foregroundStyle(.secondary)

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

    private func applySuggestion(_ entry: Food101Entry) {
        selectedFood101 = entry
        selectedPortion = .medium
        foodName = entry.label
        suggestions = []
        applyNutrition(from: entry, portion: .medium)
        focusedManualField = nil
    }

    private func applyNutrition(from entry: Food101Entry, portion: PortionSize) {
        let n = entry.nutrition(for: portion)
        caloriesText = "\(n.calories)"
        proteinText  = macroString(n.protein)
        carbsText    = macroString(n.carbs)
        fatsText     = macroString(n.fats)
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

            Text("Single Model Prediction")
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
                        singlePredictionCard(result)
                    }

                    if let error = mlErrorMessage {
                        Text("⚠️ \(error)")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                    }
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
                    Task {
                        await classifyCurrentImage()
                    }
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
            } else {
                Text("No photo selected yet.")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
        }
        .animation(.easeInOut(duration: 0.22), value: isComparisonExpanded)
    }

    private var modelComparisonToggleButton: some View {
        Button {
            Task {
                await toggleComparison()
            }
        } label: {
            HStack(spacing: 10) {
                if isComparingModels {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 15, weight: .semibold))
                }

                Text("Model comparison")
                    .fontWeight(.semibold)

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
                    Text("Confidence")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Spacer()

                    Text(percentString(result.confidence))
                        .font(.subheadline)
                        .fontWeight(.bold)
                }

                ProgressView(value: result.confidence)
                    .tint(confidenceTint(for: result.confidence))
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)

                    Text(warning)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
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
            Text("Model Comparison")
                .font(.headline)

            Text(comparisonSummary(comparison))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            VStack(spacing: 10) {
                if let mobilenet = comparison.mobilenetResult {
                    comparisonModelCard(
                        model: .mobilenet,
                        result: mobilenet,
                        isFastest: comparison.fastestModel == .mobilenet,
                        isMostConfident: comparison.mostConfidentModel == .mobilenet
                    )
                }

                if let resnet = comparison.resnetResult {
                    comparisonModelCard(
                        model: .resnet,
                        result: resnet,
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
                    comparisonBadge(
                        title: "Fastest: \(fastest.displayName)",
                        systemImage: "bolt.fill",
                        tint: .blue
                    )
                }

                if let mostConfident = comparison.mostConfidentModel {
                    comparisonBadge(
                        title: "Highest confidence: \(mostConfident.displayName)",
                        systemImage: "star.fill",
                        tint: .purple
                    )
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
                    Text(model.displayName)
                        .font(.subheadline)
                        .fontWeight(.bold)

                    Text(result.label)
                        .font(.title3)
                        .fontWeight(.semibold)
                }

                Spacer()

                HStack(spacing: 6) {
                    if isFastest {
                        miniBadge(title: "Fastest", tint: .blue)
                    }
                    if isMostConfident {
                        miniBadge(title: "Highest confidence", tint: .purple)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Confidence")
                        .font(.subheadline)
                        .fontWeight(.semibold)

                    Spacer()

                    Text(percentString(result.confidence))
                        .font(.subheadline)
                        .fontWeight(.bold)
                }

                ProgressView(value: result.confidence)
                    .tint(confidenceTint(for: result.confidence))
            }

            VStack(spacing: 8) {
                resultRow(title: "Confidence Level:", value: confidenceLabel(for: result.confidence))
                resultRow(title: "Inference Time:", value: timeString(result.inferenceTime))
            }

            if let warning = lowConfidenceMessage(for: result.confidence) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)

                    Text(warning)
                        .font(.caption)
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

    private func confidenceBadge(for confidence: Double) -> some View {
        Text(confidenceLabel(for: confidence))
            .font(.caption)
            .fontWeight(.bold)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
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
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(tint.opacity(0.14))
        .foregroundStyle(tint)
        .clipShape(Capsule())
    }

    private func miniBadge(title: String, tint: Color) -> some View {
        Text(title)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(tint.opacity(0.12))
            .foregroundStyle(tint)
            .clipShape(Capsule())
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
                        VStack(alignment: .leading, spacing: 6) {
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

                                Button(role: .destructive) {
                                    deleteItem(item)
                                } label: {
                                    Image(systemName: "trash")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(.red.opacity(0.75))
                                        .padding(.leading, 6)
                                }
                                .buttonStyle(.plain)
                            }

                            if item.protein > 0 || item.carbs > 0 || item.fats > 0 {
                                Text("💪 \(macroString(item.protein))g   🍞 \(macroString(item.carbs))g   🥑 \(macroString(item.fats))g")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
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

        let protein = Double(proteinText) ?? 0
        let carbs = Double(carbsText) ?? 0
        let fats = Double(fatsText) ?? 0

        vm.addFood(
            name: foodName.trimmingCharacters(in: .whitespacesAndNewlines),
            calories: calories,
            protein: protein,
            carbs: carbs,
            fats: fats
        )

        successHaptic()
        foodName = ""
        caloriesText = ""
        proteinText = ""
        carbsText = ""
        fatsText = ""
        selectedFood101 = nil
        suggestions = []
        hideKeyboard()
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

    private func hideKeyboard() {
        focusedManualField = nil
    }

    private func macroString(_ value: Double) -> String {
        if value.rounded(.towardZero) == value {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }

    private func resetMLState() {
        mlResult = nil
        mlErrorMessage = nil
        comparisonResult = nil
        isClassifyingImage = false
        isComparingModels = false
        isComparisonExpanded = false
    }

    private func percentString(_ value: Double) -> String {
        "\(String(format: "%.2f", value * 100))%"
    }

    private func timeString(_ value: Double) -> String {
        "\(String(format: "%.3f", value)) s"
    }

    private func confidenceLabel(for confidence: Double) -> String {
        switch confidence {
        case 0.85...:
            return "🟢 High"
        case 0.50..<0.85:
            return "🟡 Moderate"
        default:
            return "🔴 Low"
        }
    }

    private func confidenceTint(for confidence: Double) -> Color {
        switch confidence {
        case 0.85...:
            return .green
        case 0.60..<0.85:
            return .orange
        default:
            return .red
        }
    }

    private func lowConfidenceMessage(for confidence: Double) -> String? {
        guard confidence < 0.60 else { return nil }
        return "This prediction is uncertain. Try another photo with better lighting, framing, or a clearer view of the food."
    }

    private func comparisonSummary(_ comparison: MLComparisonResult) -> String {
        let agreementText = comparison.modelsAgree
            ? "Both models predicted the same label."
            : "The models predicted different labels."

        let fastestText = comparison.fastestModel.map { "\($0.displayName) was faster." } ?? ""
        let confidenceText = comparison.mostConfidentModel.map { "\($0.displayName) had the highest confidence." } ?? ""

        return [agreementText, fastestText, confidenceText]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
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
            let result = try MLService.shared.classify(
                image: image,
                modelType: selectedModel
            )
            mlResult = result
        } catch {
            mlErrorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func toggleComparison() async {
        if isComparisonExpanded {
            withAnimation(.easeInOut(duration: 0.22)) {
                isComparisonExpanded = false
            }
            return
        }

        if comparisonResult != nil {
            withAnimation(.easeInOut(duration: 0.22)) {
                isComparisonExpanded = true
            }
            return
        }

        await compareCurrentImage()
    }

    @MainActor
    private func compareCurrentImage() async {
        mlErrorMessage = nil

        guard let data = appState.selectedFoodImageData,
              let image = UIImage(data: data) else {
            mlErrorMessage = "No valid image available for comparison."
            return
        }

        isComparingModels = true
        defer { isComparingModels = false }

        do {
            let result = try MLService.shared.compareModels(image: image)
            comparisonResult = result
            withAnimation(.easeInOut(duration: 0.22)) {
                isComparisonExpanded = true
            }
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
