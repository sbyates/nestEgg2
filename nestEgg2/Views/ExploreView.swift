// Views/ExploreView.swift
import SwiftUI

struct ExploreView: View {

    @EnvironmentObject private var dataManager: DataManager
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            // TODO: Replace with your discovery / search / browse UI
            ContentUnavailableView(
                "Explore",
                systemImage: "magnifyingglass",
                description: Text("Build your discovery UI here.")
            )
            .navigationTitle("Explore")
        }
    }
}

#Preview {
    ExploreView()
        .environmentObject(DataManager.preview())
}
