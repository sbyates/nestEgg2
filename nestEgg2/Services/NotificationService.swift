// Services/NotificationService.swift
import UserNotifications
import SwiftUI

@MainActor
final class NotificationService {

    static let shared = NotificationService()
    private init() {}

    // ── Permission ────────────────────────────────────────────────────────
    func requestPermission() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            return granted
        } catch {
            AppUtilities.reportError(error)
            return false
        }
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    // ── Schedule Daily Reminder ───────────────────────────────────────────
    /// secondsMidnight: seconds since midnight for the trigger time.
    func scheduleDailyReminder(secondsMidnight: Int, title: String, body: String) {
        cancelAllReminders()

        let content         = UNMutableNotificationContent()
        content.title       = title
        content.body        = body
        content.sound       = .default

        var components      = DateComponents()
        components.hour     = secondsMidnight / 3600
        components.minute   = (secondsMidnight % 3600) / 60

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_reminder",
                                            content: content,
                                            trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error { AppUtilities.reportError(error) }
        }
    }

    func cancelAllReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["daily_reminder"]
        )
    }
}
