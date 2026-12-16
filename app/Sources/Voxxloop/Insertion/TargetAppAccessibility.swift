import AppKit
import ApplicationServices

/// Asks the frontmost app to build its accessibility tree. Electron apps only describe
/// their text fields once an assistive app sets `AXManualAccessibility`; without it,
/// focus checks cannot see the field. Other apps ignore the attribute.
enum TargetAppAccessibility {
    /// Apps macOS was told to ask about since voxxloop started. Once is enough: whoever
    /// says no should not be asked at every dictation.
    @MainActor private static var askedFor: Set<String> = []

    @MainActor
    static func wakeFrontmostApp() {
        guard let frontmost = NSWorkspace.shared.frontmostApplication else { return }
        askForControl(of: frontmost)
        let app = AXUIElementCreateApplication(frontmost.processIdentifier)
        AXUIElementSetMessagingTimeout(app, 0.1)
        AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    }

    /// If the user allowed only chosen apps and this is not one of them, macOS asks now, so
    /// that the answer is there by the time the text is.
    @MainActor
    private static func askForControl(of app: NSRunningApplication) {
        guard let bundleID = app.bundleIdentifier, bundleID != Bundle.main.bundleIdentifier,
            AccessibilityPermission.access == .chosenApps, !AccessibilityPermission.canControl(bundleID),
            askedFor.insert(bundleID).inserted
        else { return }
        AccessibilityPermission.requestControl(of: bundleID)
        Log.insertion.info("Asked for access to the frontmost app")
    }
}
