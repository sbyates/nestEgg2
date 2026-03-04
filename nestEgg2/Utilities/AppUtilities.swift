// Utilities/AppUtilities.swift
import SwiftUI

enum AppUtilities {

    static var versionString: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "\(v) (\(b))"
    }

    static var appName: String {
        Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String
            ?? Bundle.main.infoDictionary?["CFBundleName"] as? String
            ?? "nestEgg2"
    }

    static var bundleIdentifier: String {
        Bundle.main.bundleIdentifier ?? "unknown"
    }

    static let firstLaunchDate: Date = {
        let key = "appUtils_firstLaunchDate"
        if let date = UserDefaults.standard.object(forKey: key) as? Date { return date }
        let now = Date()
        UserDefaults.standard.set(now, forKey: key)
        return now
    }()

    static var isFirstLaunch: Bool {
        firstLaunchDate.timeIntervalSinceNow > -5
    }

    static func sendFeedbackEmail() {
        let email   = "support@yourcompany.com"
        let subject = "\(appName) \(versionString) Feedback"
        let body    = "\n\n\n---\n\(deviceInfo)"
        let encoded = "mailto:\(email)?subject=\(subject.urlEncoded)&body=\(body.urlEncoded)"
        guard let url = URL(string: encoded) else { return }
        #if os(iOS)
        UIApplication.shared.open(url)
        #elseif os(macOS)
        NSWorkspace.shared.open(url)
        #endif
    }

    private static var deviceInfo: String {
        #if os(iOS)
        let os = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        return "\(appName) \(versionString)\n\(os)\n\(UIDevice.current.model)"
        #elseif os(macOS)
        return "\(appName) \(versionString)\nmacOS \(ProcessInfo.processInfo.operatingSystemVersionString)"
        #else
        return "\(appName) \(versionString)"
        #endif
    }

    @inlinable
    static func reportError(_ error: Error, file: String = #fileID, line: Int = #line) {
        guard !(error is CancellationError) else {
            #if DEBUG
            print("[\(file):\(line)] CancellationError:", error)
            #endif
            return
        }
        #if DEBUG
        print("[\(file):\(line)] ⚠️ Error:", error.localizedDescription)
        #endif
        // Swap in Sentry or Crashlytics here for production
    }

    @inlinable
    static func reportError(_ message: String, file: String = #fileID, line: Int = #line) {
        reportError(NSError(domain: bundleIdentifier, code: -1,
                            userInfo: [NSLocalizedDescriptionKey: message]),
                    file: file, line: line)
    }
}

// ── Error Types ────────────────────────────────────────────────────────────

enum AppError: LocalizedError, Identifiable {
    var id: String { errorDescription ?? UUID().uuidString }

    case generic(String)
    case network(underlying: Error)
    case dataCorrupted
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .generic(let msg):  return msg
        case .network(let err): return "Network error: \(err.localizedDescription)"
        case .dataCorrupted:    return "Data appears corrupted."
        case .unauthorized:     return "Please sign in again."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .network:      return "Check your internet connection and try again."
        case .unauthorized: return "Go to Profile → Sign In."
        default:            return nil
        }
    }
}

// ── View Extension ─────────────────────────────────────────────────────────

extension View {
    func appErrorAlert(error: Binding<AppError?>) -> some View {
        alert(
            error.wrappedValue?.errorDescription ?? "Error",
            isPresented: Binding(
                get:  { error.wrappedValue != nil },
                set:  { if !$0 { error.wrappedValue = nil } }
            )
        ) {
            Button("OK", role: .cancel) { error.wrappedValue = nil }
        } message: {
            if let suggestion = error.wrappedValue?.recoverySuggestion {
                Text(suggestion)
            }
        }
    }
}

// ── String Helper ──────────────────────────────────────────────────────────

private extension String {
    var urlEncoded: String {
        addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? self
    }
}
