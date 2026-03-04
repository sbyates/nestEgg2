// Views/ProfileView.swift
import SwiftUI

struct ProfileView: View {

    @EnvironmentObject private var dataManager:    DataManager
    @EnvironmentObject private var storeManager:   StoreManager
    @EnvironmentObject private var deviceSettings: DeviceSettingsStore
    @State private var isSettingsPresented = false

    var body: some View {
        NavigationStack {
            List {
                proSection
                settingsSection
                supportSection
                aboutSection
            }
            .navigationTitle("Profile")
            .sheet(isPresented: $isSettingsPresented) {
                SettingsView()
                    .environmentObject(dataManager)
                    .environmentObject(dataManager.deviceSettings)
                    .environmentObject(storeManager)
            }
        }
    }

    // ── Pro Status ────────────────────────────────────────────────────────
    private var proSection: some View {
        Section {
            if storeManager.isPro {
                Label("Pro Member", systemImage: "star.fill")
                    .foregroundStyle(.yellow)
            } else {
                Button {
                    // TODO: Present your paywall
                } label: {
                    Label("Upgrade to Pro", systemImage: "star")
                }
            }
        } header: {
            Text("Membership")
        }
    }

    // ── Settings (iOS only — macOS uses native Settings window) ───────────
    @ViewBuilder
    private var settingsSection: some View {
        #if os(iOS)
        Section {
            Button {
                isSettingsPresented = true
            } label: {
                Label("Settings", systemImage: "gear")
            }
        }
        #endif
    }

    // ── Support ───────────────────────────────────────────────────────────
    private var supportSection: some View {
        Section("Support") {
            Link(destination: URL(string: "https://yourapp.com/support")!) {
                Label("Help & Support", systemImage: "questionmark.circle")
            }
            Button {
                AppUtilities.sendFeedbackEmail()
            } label: {
                Label("Send Feedback", systemImage: "envelope")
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
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(DataManager.preview())
        .environmentObject(StoreManager())
        .environmentObject(DeviceSettingsStore())
}
