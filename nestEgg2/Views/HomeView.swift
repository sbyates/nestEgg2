// Views/HomeView.swift
import SwiftUI
import SwiftData

struct HomeView: View {

    @EnvironmentObject private var dataManager: DataManager
    @EnvironmentObject private var appState:    AppState

    // @Query keeps the list reactive — inserts/deletes anywhere refresh this.
    @Query(
        filter: #Predicate<Item> { !$0.isHidden },
        sort:   \Item.createdAt,
        order:  .reverse
    )
    private var items: [Item]

    @State private var isAddSheetPresented = false
    @State private var searchText          = ""
    @State private var navigationPath      = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            content
                .navigationTitle("Home")
                .searchable(text: $searchText, prompt: "Search items")
                .toolbar { toolbarItems }
                .sheet(isPresented: $isAddSheetPresented) {
                    AddItemSheet().environmentObject(dataManager)
                }
                .onOpenURL { url in appState.handle(url: url) }
                .onChange(of: appState.pendingDeepLink) { _, link in
                    guard let link else { return }
                    handleDeepLink(link)
                    appState.pendingDeepLink = nil
                }
                .navigationDestination(for: Item.self) { item in
                    ItemDetailView(item: item)
                }
        }
    }

    // ── Content ───────────────────────────────────────────────────────────
    @ViewBuilder
    private var content: some View {
        if filteredItems.isEmpty {
            emptyState
        } else {
            itemList
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Items Yet", systemImage: "tray")
        } description: {
            Text("Tap + to add your first item.")
        } actions: {
            Button("Add Item") { isAddSheetPresented = true }
                .buttonStyle(.borderedProminent)
        }
    }

    private var itemList: some View {
        List {
            ForEach(filteredItems) { item in
                NavigationLink(value: item) {
                    ItemRow(item: item)
                }
                .onAppear { prefetchIfNeeded(currentItem: item) }
            }
            .onDelete { offsets in
                dataManager.deleteItems(at: offsets, in: filteredItems)
            }
        }
        .listStyle(.plain)
    }

    // ── Toolbar ───────────────────────────────────────────────────────────
    @ToolbarContentBuilder
    private var toolbarItems: some ToolbarContent {
        #if os(iOS)
        ToolbarItem(placement: .topBarTrailing) {
            Button("Add", systemImage: "plus") { isAddSheetPresented = true }
        }
        #else
        ToolbarItem(placement: .primaryAction) {
            Button("Add", systemImage: "plus") { isAddSheetPresented = true }
        }
        #endif
    }

    // ── Filtering ─────────────────────────────────────────────────────────
    private var filteredItems: [Item] {
        guard !searchText.isEmpty else { return items }
        return items.filter { $0.title.localizedCaseInsensitiveContains(searchText) }
    }

    // ── Infinite Scroll Hook ──────────────────────────────────────────────
    private func prefetchIfNeeded(currentItem: Item) {
        guard let index = filteredItems.firstIndex(of: currentItem),
              index >= filteredItems.count - 5 else { return }
        // Load next page here if your data source is paginated
    }

    // ── Deep Link ─────────────────────────────────────────────────────────
    private func handleDeepLink(_ url: URL) {
        // Example: myapp://item/some-uuid
        // guard url.host == "item",
        //       let idStr = url.pathComponents.dropFirst().first,
        //       let id = UUID(uuidString: idStr),
        //       let item = items.first(where: { $0.id == id })
        // else { return }
        // navigationPath.append(item)
    }
}

// ── Item Row ──────────────────────────────────────────────────────────────
struct ItemRow: View {
    let item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.title)
                .font(.headline)
            if !item.notes.isEmpty {
                Text(item.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

// ── Item Detail ───────────────────────────────────────────────────────────
struct ItemDetailView: View {
    let item: Item

    var body: some View {
        Form {
            Section("Details") {
                LabeledContent("Title", value: item.title)
                if !item.notes.isEmpty {
                    LabeledContent("Notes", value: item.notes)
                }
                LabeledContent("Created") {
                    Text(item.createdAt, format: .dateTime)
                }
            }
        }
        .navigationTitle(item.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

// ── Add Item Sheet ────────────────────────────────────────────────────────
struct AddItemSheet: View {
    @EnvironmentObject private var dataManager: DataManager
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("New Item") {
                    TextField("Title", text: $title)
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Add Item")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        dataManager.addItem(title: title)
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        #if os(macOS)
        .frame(width: 380, height: 240)
        #endif
    }
}

#Preview {
    HomeView()
        .environmentObject(DataManager.preview())
        .environmentObject(AppState())
}
