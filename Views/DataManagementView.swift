import SwiftUI

struct DataManagementView: View {
    @EnvironmentObject private var appState: AppState
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @State private var showClearConfirm = false

    private var pageBackground: Color {
        colorScheme == .dark
            ? Color(red: 0.09, green: 0.09, blue: 0.10)
            : Color(uiColor: .systemGroupedBackground)
    }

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
                .padding(.bottom, 36)
            }
        }
        .background(pageBackground)
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(
            "Clear all logged data?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear All Data", role: .destructive) {
                // Placeholder — implement when persistence layer exposes a clearAll API
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes all food logs. This action cannot be undone.")
        }
    }

    // MARK: - Data Actions Card

    private var dataActionsCard: some View {
        ZStack(alignment: .topLeading) {
            SubpageCardSurface()

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Manage Your Data")
                        .font(.system(size: 15, weight: .semibold))
                    Text("Export or reset your food log")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(18)
                .padding(.bottom, 2)

                Divider().opacity(0.38)

                // Export — coming soon (dimmed)
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.green.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Image(systemName: "square.and.arrow.up.fill")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.green)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Export Data")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.primary)
                        Text("Coming soon")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.secondary.opacity(0.30))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .opacity(0.45)

                Divider()
                    .padding(.leading, 16 + 36 + 14)
                    .opacity(0.30)

                // Clear data
                Button {
                    showClearConfirm = true
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9)
                                .fill(Color.red.opacity(0.10))
                                .frame(width: 36, height: 36)
                            Image(systemName: "trash.fill")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(.red)
                        }

                        Text("Clear All Data")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.red)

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

                Text("All your data stays on your device. No sign-in or internet connection needed.")
                    .font(.caption2)
                    .foregroundStyle(Color.secondary.opacity(0.65))
                    .padding(.top, 2)
            }
            .padding(18)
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
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DataManagementView()
    }
    .environmentObject(AppState())
}
