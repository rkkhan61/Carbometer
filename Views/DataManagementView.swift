import SwiftUI

struct DataManagementView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @State private var showClearConfirm = false
    @State private var showResetDone = false
    @State private var isExporting = false
    @State private var exportItems: [Any] = []
    @State private var showShareSheet = false
    @State private var exportError: String?

    private var pageBackground: Color { Color.appGroupedBackground(colorScheme) }

    var body: some View {
        VStack(spacing: 0) {
            SubpageHeaderView(title: "Data Management") { dismiss() }
                .padding(.horizontal, 20)
                .padding(.top, 6)
                .padding(.bottom, 10)

            Divider().opacity(0.3)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    dataActionsCard
                    aboutCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .safeAreaInset(edge: .bottom) { Color.clear.frame(height: 108) }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(
            "Clear all data?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear All Data", role: .destructive) {
                performFullReset()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all food logs, weight history, body metrics, and saved settings. This action cannot be undone.")
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSheet(items: exportItems)
        }
        .alert("Export Failed", isPresented: Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(exportError ?? "")
        }
    }

    // MARK: - Data Actions Card

    private var dataActionsCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("Manage Your Data")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                        if showResetDone {
                            HStack(spacing: 4) {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                                    .font(.system(size: 13))
                                Text("Reset complete")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(.green)
                            }
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    Text("Export or reset all local app data")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .padding(.bottom, 2)

                Divider().opacity(0.38)

                // Export Data
                Button {
                    startExport()
                } label: {
                    HStack(spacing: 14) {
                        actionIcon("square.and.arrow.up.fill", color: .green)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Export Data")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.primary)
                            Text("JSON & CSV — all logs, goals, weight")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if isExporting {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.secondary.opacity(0.45))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isExporting)

                Divider()
                    .padding(.leading, 16 + 36 + 14)
                    .opacity(0.30)

                // Clear all data
                Button {
                    showClearConfirm = true
                } label: {
                    HStack(spacing: 14) {
                        actionIcon("trash.fill", color: .red)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Clear All Data")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.red)
                            Text("Food logs, weight, metrics & settings")
                                .font(.caption)
                                .foregroundStyle(Color.red.opacity(0.65))
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - About Card

    private var aboutCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.gray.opacity(0.10))
                            .frame(width: 36, height: 36)
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    Text("About Carbometer")
                        .font(.system(size: 15, weight: .semibold))
                }

                Divider().opacity(0.4)

                VStack(spacing: 0) {
                    aboutRow(label: "Version", value: "1.0.0")
                    Divider().opacity(0.28)
                    aboutRow(label: "Storage", value: "Local only")
                    Divider().opacity(0.28)
                    aboutRow(label: "AI Features", value: "On-device")
                    Divider().opacity(0.28)
                    aboutRow(label: "Account required", value: "No")
                }

                Text("All data stays on your device. No sign-in or internet required.")
                    .font(.caption2)
                    .foregroundStyle(Color.secondary.opacity(0.65))
                    .padding(.top, 2)
            }
            .padding(18)
        }
    }

    // MARK: - Shared Subviews

    @ViewBuilder
    private func actionIcon(_ systemName: String, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 9)
                .fill(color.opacity(0.10))
                .frame(width: 36, height: 36)
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    private func aboutRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 10)
    }

    // MARK: - Export

    private func startExport() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        isExporting = true
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let urls = try ExportService.shared.exportAll()
                DispatchQueue.main.async {
                    exportItems = urls
                    isExporting = false
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showShareSheet = true
                }
            } catch {
                DispatchQueue.main.async {
                    isExporting = false
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                    exportError = error.localizedDescription
                }
            }
        }
    }

    // MARK: - Full Reset

    private func performFullReset() {
        // 1. Clear all time-series data on disk
        LocalLogStore.shared.clearAllLogs()
        LocalWeightStore.shared.clearAll()
        LocalWaterStore.shared.clearAll()

        // 2. Reset live AppState (triggers AppState's $goals / $log sinks,
        //    which re-save defaults — UserSettingsStore.clearAll() below overrides them)
        appState.goals = UserGoals()
        appState.log   = DailyLog()

        // 3. Wipe all scalar settings last (so defaults written by step 2 are removed)
        UserSettingsStore.shared.clearAll()

        // 4. Signal all observing views to re-read their data from the now-empty stores
        appState.resetVersion += 1

        UINotificationFeedbackGenerator().notificationOccurred(.success)

        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            showResetDone = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeOut(duration: 0.3)) { showResetDone = false }
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DataManagementView()
    }
    .environmentObject(AppState())
}

// MARK: - Share Sheet

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
