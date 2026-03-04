// DataManager.swift
import SwiftUI
import SwiftData
import CloudKit
import Combine

@MainActor
final class DataManager: ObservableObject {

    // ── Public State ──────────────────────────────────────────────────────
    @Published private(set) var isInitialSyncInProgress: Bool = false
    @Published private(set) var settings: AppSettings?

    // ── Child Services ────────────────────────────────────────────────────
    let deviceSettings: DeviceSettingsStore

    // ── SwiftData Stack ───────────────────────────────────────────────────
    let modelContainer: ModelContainer
    var modelContext: ModelContext { modelContainer.mainContext }

    // ── Init ──────────────────────────────────────────────────────────────
    init(inMemory: Bool = false, deviceSettings: DeviceSettingsStore? = nil) {
        let ds = deviceSettings ?? DeviceSettingsStore()
        self.deviceSettings = ds

        // Register ALL @Model types here. Add new models to this array.
        let schema = Schema([
            Item.self,
            AppSettings.self
        ])

        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        } else if ds.iCloudSyncEnabled {
            config = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .automatic
            )
        } else {
            config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        }

        do {
            modelContainer = try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("❌ Failed to create ModelContainer: \(error)")
        }

        Task { await self.loadOrCreateSettings() }
    }

    // ── CloudKit ──────────────────────────────────────────────────────────
    func beginCloudKitSyncIfEnabled() {
        guard deviceSettings.iCloudSyncEnabled else { return }
        let count = (try? modelContext.fetchCount(FetchDescriptor<Item>())) ?? 0
        guard count == 0 else { return }

        isInitialSyncInProgress = true
        Task {
            for _ in 0..<30 {
                try? await Task.sleep(for: .seconds(1))
                let c = (try? modelContext.fetchCount(FetchDescriptor<Item>())) ?? 0
                if c > 0 {
                    isInitialSyncInProgress = false
                    return
                }
            }
            isInitialSyncInProgress = false
        }
    }

    // ── AppSettings ───────────────────────────────────────────────────────
    private func loadOrCreateSettings() async {
        let descriptor = FetchDescriptor<AppSettings>()
        if let existing = try? modelContext.fetch(descriptor).first {
            settings = existing
        } else {
            let fresh = AppSettings()
            modelContext.insert(fresh)
            try? modelContext.save()
            settings = fresh
        }
    }

    func updateSettings(_ mutate: (AppSettings) -> Void) {
        guard let settings else { return }
        mutate(settings)
        save()
        objectWillChange.send()
    }

    // ── Save ──────────────────────────────────────────────────────────────
    func save() {
        guard modelContext.hasChanges else { return }
        do {
            try modelContext.save()
        } catch {
            AppUtilities.reportError(error)
        }
    }

    // ── Item CRUD (Template — replace with your real model methods) ───────
    func fetchAllItems() -> [Item] {
        let descriptor = FetchDescriptor<Item>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func addItem(title: String) {
        let item = Item(title: title)
        modelContext.insert(item)
        save()
    }

    func deleteItem(_ item: Item) {
        modelContext.delete(item)
        save()
    }

    func deleteItems(at offsets: IndexSet, in items: [Item]) {
        offsets.map { items[$0] }.forEach { modelContext.delete($0) }
        save()
    }

    // ── CSV Export ──────────────────────────────────────────────────────────
    func exportCSV() throws -> URL {
        let items = fetchAllItems()
        return try CSVExportService.temporaryCSVFile(from: items)
    }

    // ── Preview / Test Helpers ────────────────────────────────────────────
    static func preview(withSampleData: Bool = true) -> DataManager {
        let dm = DataManager(inMemory: true)
        if withSampleData {
            #if DEBUG
            dm.generateSampleData(count: 10)
            #endif
        }
        return dm
    }

    #if DEBUG
    func generateSampleData(count: Int = 20) {
        for i in 1...count {
            let item = Item(title: "Sample Item \(i)",
                            notes: "Notes for item \(i)")
            modelContext.insert(item)
        }
        try? modelContext.save()
    }
    #endif
}
