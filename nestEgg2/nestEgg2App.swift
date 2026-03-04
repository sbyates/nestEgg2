// nestEgg2App.swift
import SwiftUI
import SwiftData

@main
struct nestEgg2App: App {

    @StateObject private var dataManager   = DataManager()
    @StateObject private var storeManager  = StoreManager()
    @StateObject private var appState      = AppState()

    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #elseif os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.modelContext, dataManager.modelContext)
                .environmentObject(dataManager)
                .environmentObject(dataManager.deviceSettings)
                .environmentObject(storeManager)
                .environmentObject(appState)
                .preferredColorScheme(resolvedColorScheme)
                .task { await startupTasks() }
        }
        .modelContainer(dataManager.modelContainer)

        #if os(macOS)
        Settings {
            SettingsView()
                .environmentObject(dataManager)
                .environmentObject(dataManager.deviceSettings)
                .environmentObject(storeManager)
        }
        #endif
    }

    @MainActor
    private func startupTasks() async {
        await appState.restoreSession()
        await storeManager.refreshPurchasedProducts()
        dataManager.beginCloudKitSyncIfEnabled()
    }

    private var resolvedColorScheme: ColorScheme? {
        switch dataManager.settings?.appearance ?? .system {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}
