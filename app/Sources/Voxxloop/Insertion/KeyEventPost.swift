import CoreGraphics

/// Sends synthetic key events to the app with the focus. Needs Accessibility access.
enum KeyEventPost {
    static func post(_ events: [CGEvent]) {
        let tap = location(for: AccessibilityPermission.access)
        for event in events {
            event.post(tap: tap)
        }
    }

    /// Where the events enter the system. With access to chosen apps only, macOS 27.3
    /// rejects every event posted at the HID tap, also one for an app the user allowed
    /// ("EventQuarantine: reject a post at the HID tap" in the log of the WindowServer).
    static func location(for access: ControlAccess) -> CGEventTapLocation {
        access == .chosenApps ? .cgSessionEventTap : .cghidEventTap
    }
}
