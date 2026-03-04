// DeviceSettingsStore.swift
import Foundation
import Combine

final class DeviceSettingsStore: ObservableObject {

    @Published var iCloudSyncEnabled: Bool {
        didSet { UserDefaults.standard.set(iCloudSyncEnabled, forKey: Keys.iCloudSync) }
    }

    @Published var notificationsEnabled: Bool {
        didSet { UserDefaults.standard.set(notificationsEnabled, forKey: Keys.notifications) }
    }

    @Published var healthKitEnabled: Bool {
        didSet { UserDefaults.standard.set(healthKitEnabled, forKey: Keys.healthKit) }
    }

    @Published var reminderTimeSecondsMidnight: Int {
        didSet { UserDefaults.standard.set(reminderTimeSecondsMidnight, forKey: Keys.reminderTime) }
    }

    init() {
        let ud = UserDefaults.standard
        iCloudSyncEnabled           = ud.bool(forKey: Keys.iCloudSync)
        notificationsEnabled        = ud.bool(forKey: Keys.notifications)
        healthKitEnabled            = ud.bool(forKey: Keys.healthKit)
        reminderTimeSecondsMidnight = ud.integer(forKey: Keys.reminderTime)
    }

    func update(_ mutate: (DeviceSettingsStore) -> Void) {
        mutate(self)
        objectWillChange.send()
    }

    private enum Keys {
        static let iCloudSync    = "ds_iCloudSyncEnabled"
        static let notifications = "ds_notificationsEnabled"
        static let healthKit     = "ds_healthKitEnabled"
        static let reminderTime  = "ds_reminderTimeSecondsMidnight"
    }
}
