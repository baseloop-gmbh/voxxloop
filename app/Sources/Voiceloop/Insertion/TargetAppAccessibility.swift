import AppKit
import ApplicationServices

/// Asks the frontmost app to build its accessibility tree. Electron apps only describe
/// their text fields once an assistive app sets `AXManualAccessibility`; without it,
/// focus checks cannot see the field. Other apps ignore the attribute.
enum TargetAppAccessibility {
    @MainActor
    static func wakeFrontmostApp() {
        guard let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier else { return }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.1)
        AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    }
}
