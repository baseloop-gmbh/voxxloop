import AppKit
import ApplicationServices

/// Accessibility access, needed to post Cmd+V into other apps.
enum AccessibilityPermission {
    static var isGranted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt that leads to System Settings.
    static func request() {
        // The value of kAXTrustedCheckOptionPrompt, spelled out because the imported
        // global is not concurrency-safe under Swift 6.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }
}
