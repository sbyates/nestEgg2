// Models/Item.swift
import SwiftData
import Foundation

// ── Template Model ─────────────────────────────────────────────────────────
// Replace title/notes with your real domain fields.
// Keep id, createdAt, updatedAt, isHidden — they are structural.

@Model
final class Item {

    var id:        UUID   = UUID()
    var title:     String = ""
    var notes:     String = ""
    var createdAt: Date   = Date()
    var updatedAt: Date   = Date()
    var isHidden:  Bool   = false

    init(title: String = "", notes: String = "") {
        self.id        = UUID()
        self.title     = title
        self.notes     = notes
        self.createdAt = Date()
        self.updatedAt = Date()
    }

    func touch() {
        updatedAt = Date()
    }
}

// ── App Settings (SwiftData singleton) ────────────────────────────────────
// One instance only — DataManager creates it on first launch.

@Model
final class AppSettings {

    var appearanceRaw: String = AppAppearance.system.rawValue

    var appearance: AppAppearance {
        get { AppAppearance(rawValue: appearanceRaw) ?? .system }
        set { appearanceRaw = newValue.rawValue }
    }

    // Add more synced user prefs here as your app grows.

    init() {}
}

// ── Appearance Enum ────────────────────────────────────────────────────────

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "system"
    case light  = "light"
    case dark   = "dark"

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
}
