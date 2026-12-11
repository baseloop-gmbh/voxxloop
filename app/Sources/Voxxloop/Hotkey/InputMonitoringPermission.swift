import CoreGraphics
import Foundation

/// Input Monitoring lets an event tap see key presses. Only needed for the Fn key, and
/// only if macOS does not accept the tap on the strength of Accessibility access.
enum InputMonitoringPermission {
    static var isGranted: Bool {
        CGPreflightListenEventAccess()
    }

    /// Adds voxxloop to the list in System Settings and asks the user once.
    static func request() {
        _ = CGRequestListenEventAccess()
    }

    static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
}
