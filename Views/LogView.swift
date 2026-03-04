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

    // Camera sheet
    @State private var showCamera: Bool = false

    // Barcode scanner sheet
    @State private var showScanner: Bool = false

    init() {
        _vm = StateObject(wrappedValue: LogViewModel(appState: AppState()))
        // Temporary placeholder; we replace it onAppear with the real environment AppState.
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                HStack {
                    Text("Total today")
                        .font(.headline)

                    Spacer()

                    Text("\(appState.log.totalCalories) kcal")
                        .font(.title3)
                        .bold()
                }
                .padding()
                .background(.ultraThinMaterial)

                Divider()

                List {
                    Section("Add Food (Manual)") {
                        TextField("Food name", text: $foodName)

                        TextField("Calories", text: $caloriesText)
                            .keyboardType(.numberPad)

                        Button("Add") {
                            addTapped()
                        }
                        .disabled(!canAdd)
                    }

                    Section("Photo Logging") {

                        Button {
                            showScanner = true
                        } label: {
                            Label("Scan barcode", systemImage: "barcode.viewfinder")
                        }

                        PhotosPicker(
                            selection: $selectedPhotoItem,
                            matching: .images,
                            photoLibrary: .shared()
                        ) {
                            Label("Choose photo", systemImage: "photo")
                        }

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
                        } else {
                            Text("No photo selected yet.")
                                .foregroundStyle(.secondary)
                        }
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
                .onChange(of: selectedPhotoItem) { _, newItem in
                    Task { await loadSelectedPhoto(newItem) }
                }
            }
            .navigationTitle("Log")
            .onAppear {
                vm.appState = appState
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
                        print("Scanned barcode:", code)
                        showScanner = false
                    },
                    onCancel: {
                        showScanner = false
                    }
                )
                .ignoresSafeArea()
            }
        }
    }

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
