import AppKit
import ApplicationServices

/// The permission to control other apps, needed to post Cmd+V into them and to read the
/// selection. macOS calls it Accessibility in its API and, depending on the version,
/// something else in System Settings (`ControlSettingsPane`).
enum AccessibilityPermission {
    /// Whether voxxloop may control at least one app. Says nothing about the frontmost one.
    static var isGranted: Bool {
        AXIsProcessTrusted()
    }

    static var access: ControlAccess {
        guard isGranted else { return .notAllowed }
        // Before macOS 27.3 there is only all or nothing.
        guard let allApps = TrustCheck.allApps else { return .allApps }
        return TrustCheck.isTrusted(for: allApps) ? .allApps : .chosenApps
    }

    /// Whether voxxloop may control this app right now. Not cached: the user can change it
    /// at any time, and an approval can end after a day.
    static func canControl(_ bundleID: String) -> Bool {
        guard isGranted else { return false }
        return TrustCheck.isTrusted(for: bundleID as CFString)
    }

    /// The name of the app with the focus, if the user allowed other apps but not this one.
    /// macOS drops keystrokes to it without an error. `nil` if voxxloop may control it, and
    /// also if it may control nothing at all.
    @MainActor
    static var deniedTarget: String? {
        guard access == .chosenApps else { return nil }
        guard let bundleID = FocusedTextReader.focusedAppBundleID() else { return String(localized: "this app") }
        // The practice field of the setup guide.
        guard bundleID != Bundle.main.bundleIdentifier, !canControl(bundleID) else { return nil }
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).first
        return app?.localizedName ?? bundleID
    }

    /// Leads the user to System Settings.
    @MainActor
    static func request() {
        if ControlSettingsPane.current == .protectionOverride {
            // The system prompt no longer appears for apps without an entitlement.
            openSettings()
        } else {
            // The value of kAXTrustedCheckOptionPrompt, spelled out because the imported
            // global is not concurrency-safe under Swift 6.
            let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
            _ = AXIsProcessTrustedWithOptions(options)
        }
    }

    @MainActor
    static func openSettings() {
        if let url = ControlSettingsPane.url { NSWorkspace.shared.open(url) }
    }

    /// Lets macOS ask the user about one more app. Does not wait for the answer.
    static func requestControl(of bundleID: String) {
        _ = TrustCheck.isTrusted(for: bundleID as CFString, prompt: true)
    }
}
