import AppKit
import ApplicationServices

/// Reads the frontmost app and the title of its focused window through Accessibility.
@MainActor
final class SystemDictationTargetReader: DictationTargetReader {
    /// How long to wait for an app that does not answer.
    private static let timeout: Float = 0.1

    func target() async -> DictationTarget? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        return DictationTarget(
            bundleID: app.bundleIdentifier, appName: app.localizedName,
            windowTitle: Self.titleOfFocusedWindow(of: app.processIdentifier))
    }

    private static func titleOfFocusedWindow(of pid: pid_t) -> String? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, timeout)
        var window: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success,
            let window, CFGetTypeID(window) == AXUIElementGetTypeID()
        else { return nil }
        let element = unsafeDowncast(window, to: AXUIElement.self)
        AXUIElementSetMessagingTimeout(element, timeout)
        var title: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &title) == .success else {
            return nil
        }
        return title as? String
    }
}
