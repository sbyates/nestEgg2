// ContentView.swift
import SwiftUI

// ── Tab Destination Enum ──────────────────────────────────────────────────
// Add or remove cases here. Keep label and icon in sync.
enum AppTab: String, CaseIterable, Identifiable {
    case home    = "Home"
    case explore = "Explore"
    case profile = "Profile"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .home:    return "house"
        case .explore: return "magnifyingglass"
        case .profile: return "person"
        }
    }

    var label: String { rawValue }
}

// ── Root View ─────────────────────────────────────────────────────────────
struct ContentView: View {

    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var appState:    AppState
    @State private var selectedTab: AppTab = .home

    var body: some View {
        Group {
            if dataManager.isInitialSyncInProgress {
                InitialSyncView()
            } else if appState.needsOnboarding {
                OnboardingView()
            } else {
                mainNavigation
            }
        }
        .animation(.easeInOut(duration: 0.25), value: appState.needsOnboarding)
    }

    // ── Main Navigation ───────────────────────────────────────────────────
    @ViewBuilder
    private var mainNavigation: some View {
        #if os(macOS)
        macOSNavigation
        #else
        adaptiveTabView
        #endif
    }

    // ── iOS / iPadOS: Adaptive TabView ────────────────────────────────────
    @ViewBuilder
    private var adaptiveTabView: some View {
        if #available(iOS 18.0, *) {
            TabView(selection: $selectedTab) {
                ForEach(AppTab.allCases) { tab in
                    Tab(tab.label, systemImage: tab.icon, value: tab) {
                        tabContent(for: tab)
                    }
                }
            }
            .tabViewStyle(.sidebarAdaptable)
        } else {
            TabView(selection: $selectedTab) {
                ForEach(AppTab.allCases) { tab in
                    tabContent(for: tab)
                        .tabItem { Label(tab.label, systemImage: tab.icon) }
                        .tag(tab)
                }
            }
        }
    }

    // ── macOS: NavigationSplitView ────────────────────────────────────────
    @ViewBuilder
    private var macOSNavigation: some View {
        NavigationSplitView {
            List {
                ForEach(AppTab.allCases) { tab in
                    Button {
                        selectedTab = tab
                    } label: {
                        Label(tab.label, systemImage: tab.icon)
                    }
                    .listRowBackground(selectedTab == tab ? Color.accentColor.opacity(0.2) : Color.clear)
                }
            }
            .navigationTitle("nestEgg2")
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            tabContent(for: selectedTab)
        }
        .frame(minWidth: 900, minHeight: 600)
    }

    // ── Tab Content Router ────────────────────────────────────────────────
    @ViewBuilder
    private func tabContent(for tab: AppTab) -> some View {
        switch tab {
        case .home:    HomeView()
        case .explore: ExploreView()
        case .profile: ProfileView()
        }
    }
}

// ── Loading Screen (CloudKit initial sync) ────────────────────────────────
struct InitialSyncView: View {
    var body: some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Syncing your data…")
                .foregroundStyle(.secondary)
        }
    }
}

// ── Onboarding ────────────────────────────────────────────────────────────
struct OnboardingView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            Image(systemName: "app.gift")
                .font(.system(size: 80))
                .foregroundStyle(.tint)
            Text("Welcome to nestEgg2")
                .font(.largeTitle.bold())
            Text("Replace this with your real onboarding flow.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Spacer()
            Button("Get Started") {
                appState.completeOnboarding()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 40)
        }
        .padding()
    }
}

#Preview {
    ContentView()
        .environmentObject(DataManager.preview())
        .environmentObject(AppState())
        .environmentObject(StoreManager())
}
