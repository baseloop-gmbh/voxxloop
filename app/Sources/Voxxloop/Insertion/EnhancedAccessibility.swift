import AppKit
import ApplicationServices

/// Chromium-based apps such as the new Teams describe their text fields only while an
/// assistive app has set `AXEnhancedUserInterface` on them; they ignore
/// `AXManualAccessibility`. The setting also slows down window animations, so it is
/// switched on only while text is inserted and put back afterwards.
enum EnhancedAccessibility {
    static let attribute = "AXEnhancedUserInterface"
    /// How long the app gets to describe its text field. Measured with Teams: under
    /// 200 ms.
    static let attempts = 15
    static let interval: Duration = .milliseconds(20)

    /// Switches the setting on for the frontmost app and waits until the app reports a
    /// focused element. Returns `nil`, with the setting put back, if it reports none or
    /// already had the setting on.
    @MainActor
    static func revealFocus() async -> RevealedFocus? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let pid = app.processIdentifier
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, 0.1)
        var current: CFTypeRef?
        AXUIElementCopyAttributeValue(element, attribute as CFString, &current)
        guard (current as? Bool) != true else { return nil }

        // Teams answers "not implemented" here and still switches it on, so the result
        // says nothing.
        AXUIElementSetAttributeValue(element, attribute as CFString, kCFBooleanTrue)
        let restore: @MainActor () -> Void = {
            let element = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(element, 0.1)
            AXUIElementSetAttributeValue(element, attribute as CFString, kCFBooleanFalse)
        }
        let start = ContinuousClock.now
        for _ in 0..<attempts {
            try? await Task.sleep(for: interval)
            let state = FocusedTextReader.focusState(in: pid)
            if state != .nothing, state != .unknown {
                Log.timing("revealing the text field", since: start, logger: Log.insertion)
                return RevealedFocus(state: state, context: FocusedTextReader.cursorContext(in: pid), restore: restore)
            }
        }
        restore()
        Log.insertion.info("No text field revealed in \(app.bundleIdentifier ?? "unknown", privacy: .public)")
        return nil
    }
}
