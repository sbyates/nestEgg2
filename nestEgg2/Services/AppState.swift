// AppState.swift
import SwiftUI
import StoreKit
import Combine

@MainActor
final class AppState: ObservableObject {

    @Published private(set) var needsOnboarding: Bool
    @Published var pendingDeepLink: URL?
    @Published var activeError: AppError?

    private enum Keys {
        static let onboardingComplete = "appState_onboardingComplete"
        static let hasRequestedReview = "appState_hasRequestedReview"
    }

    init() {
        needsOnboarding = !UserDefaults.standard.bool(forKey: Keys.onboardingComplete)
    }

    func restoreSession() async {
        // Add auth restore logic here (e.g. check keychain for token)
    }

    func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: Keys.onboardingComplete)
        withAnimation { needsOnboarding = false }
    }

    func show(error: AppError) {
        activeError = error
    }

    func clearError() {
        activeError = nil
    }

    func handle(url: URL) {
        pendingDeepLink = url
        // Parse url.host / url.pathComponents to navigate
    }

    // Call after a successful positive user action (save, milestone, etc.)
    // Guards: 7+ days since install, not already asked.
    func requestReviewIfAppropriate(requestReview: RequestReviewAction) {
        let sevenDays: TimeInterval = 7 * 24 * 60 * 60
        let alreadyRequested = UserDefaults.standard.bool(forKey: Keys.hasRequestedReview)
        let isOldEnough = AppUtilities.firstLaunchDate < Date.now.addingTimeInterval(-sevenDays)

        guard !AppUtilities.isFirstLaunch, !alreadyRequested, isOldEnough else { return }

        requestReview()
        UserDefaults.standard.set(true, forKey: Keys.hasRequestedReview)
    }
}
