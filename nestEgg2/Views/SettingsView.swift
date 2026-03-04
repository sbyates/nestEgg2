// Views/SettingsView.swift
// Used as:
//   iOS     → .sheet() from ProfileView
//   macOS   → Native Settings window (declared in nestEgg2App.swift)

import SwiftUI

struct SettingsView: View {

    @EnvironmentObject private var dataManager:    DataManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @EnvironmentObject private var storeManager:   StoreManager
    @Environment(\.dismiss) private var dismiss
    @State private var showDeleteConfirmation = false
    @State private var isExportSheetPresented = false
    @State private var exportURL: URL?

    var body: some View {
        NavigationStack {
            Form {
                appearanceSection
                syncSection
                notificationsSection
                purchaseSection
                dataSection
                aboutSection
            }
            .navigationTitle("Settings")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            #endif
            .sheet(isPresented: $isExportSheetPresented) {
                if let url = exportURL {
                    ShareSheet(url: url)
                }
            }
        }
        #if os(macOS)
        .frame(width: 480, height: 520)
        #endif
    }

    // ── Appearance ────────────────────────────────────────────────────────
    private var appearanceSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: Binding(
                get:  { dataManager.settings?.appearance ?? .system },
                set:  { newVal in dataManager.updateSettings { $0.appearance = newVal } }
            )) {
                ForEach(AppAppearance.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // ── iCloud Sync ───────────────────────────────────────────────────────
    private var syncSection: some View {
        Section {
            Toggle("Sync with iCloud", isOn: $deviceSettings.iCloudSyncEnabled)
        } header: {
            Text("iCloud")
        } footer: {
            Text("Changes take effect after restarting the app.")
        }
    }

    // ── Notifications ─────────────────────────────────────────────────────
    private var notificationsSection: some View {
        Section("Notifications") {
            Toggle("Daily Reminder", isOn: $deviceSettings.notificationsEnabled)
            if deviceSettings.notificationsEnabled {
                Text("Add a DatePicker here for reminder time")
                    .foregroundStyle(.secondary)
                    .font(.caption)
            }
        }
    }

    // ── In-App Purchases ──────────────────────────────────────────────────
    @ViewBuilder
    private var purchaseSection: some View {
        Section("Pro") {
            if storeManager.isPro {
                Label("Pro Active", systemImage: "checkmark.seal.fill")
                    .foregroundStyle(.green)
            } else {
                Button("View Pro Features") {
                    // TODO: present paywall
                }
            }
            Button("Restore Purchases") {
                Task { try? await storeManager.restorePurchases() }
            }
        }
    }

    // ── Data ──────────────────────────────────────────────────────────────
    private var dataSection: some View {
        Section("Data") {
            Button("Export Data (CSV)") {
                do {
                    let url = try dataManager.exportCSV()
                    exportURL = url
                    isExportSheetPresented = true
                } catch {
                    AppUtilities.reportError(error)
                }
            }
            Button("Delete All Data", role: .destructive) {
                showDeleteConfirmation = true
            }
            .confirmationDialog(
                "Delete All Data?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete", role: .destructive) {
                    // dataManager.deleteAllItems()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This cannot be undone.")
            }
        }
    }

    // ── About ─────────────────────────────────────────────────────────────
    private var aboutSection: some View {
        Section("About") {
            LabeledContent("Version", value: AppUtilities.versionString)
            Link("Privacy Policy",
                 destination: URL(string: "https://yourapp.com/privacy")!)
            Link("Terms of Service",
                 destination: URL(string: "https://yourapp.com/terms")!)
            Button("Send Feedback") {
                AppUtilities.sendFeedbackEmail()
            }
        }
    }
}

// Cross-platform share sheet
struct ShareSheet: View {
    let url: URL

    var body: some View {
        #if os(iOS)
        ShareLink(item: url) {
            Label("Share CSV", systemImage: "square.and.arrow.up")
        }
        .padding()
        #else
        VStack(spacing: 16) {
            Text("Your export is ready.")
            Button("Reveal in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        #endif
    }
}

#Preview {
    SettingsView()
        .environmentObject(DataManager.preview())
        .environmentObject(DeviceSettingsStore())
        .environmentObject(StoreManager())
}
