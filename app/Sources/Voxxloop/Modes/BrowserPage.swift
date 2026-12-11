import AppKit
import ApplicationServices

/// Reads the address of the page the cursor is in, from browsers that report it through
/// Accessibility (SPEC section 4, Websites).
enum BrowserPage {
    static let browserBundleIDs: Set<String> = [
        "com.apple.Safari",
        "com.apple.SafariTechnologyPreview",
        "com.google.Chrome",
        "com.microsoft.edgemac",
        "company.thebrowser.Browser",  // Arc
        "com.brave.Browser",
    ]

    /// How far up from the focused element a web area is searched for.
    private static let maxDepth = 40

    /// The frontmost browser's page address, or `nil` for other apps and when it cannot
    /// be read.
    @MainActor
    static func frontmostURL() -> URL? {
        guard let app = NSWorkspace.shared.frontmostApplication,
            let bundleID = app.bundleIdentifier, browserBundleIDs.contains(bundleID)
        else { return nil }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(element, 0.1)
        return urlOfFocusedWebArea(in: element) ?? urlOfFocusedWindow(in: element)
    }

    /// The web area that contains the focused element carries the page address.
    private static func urlOfFocusedWebArea(in app: AXUIElement) -> URL? {
        guard var element = element(kAXFocusedUIElementAttribute, of: app) else { return nil }
        for _ in 0..<maxDepth {
            if string(kAXRoleAttribute, of: element) == "AXWebArea" {
                return url(kAXURLAttribute, of: element)
            }
            guard let parent = self.element(kAXParentAttribute, of: element) else { return nil }
            element = parent
        }
        return nil
    }

    /// Some browsers give the address as the window's document instead.
    private static func urlOfFocusedWindow(in app: AXUIElement) -> URL? {
        guard let window = element(kAXFocusedWindowAttribute, of: app) else { return nil }
        return url(kAXDocumentAttribute, of: window)
    }

    private static func value(_ attribute: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    private static func element(_ attribute: String, of element: AXUIElement) -> AXUIElement? {
        guard let value = value(attribute, of: element), CFGetTypeID(value) == AXUIElementGetTypeID() else {
            return nil
        }
        return unsafeDowncast(value, to: AXUIElement.self)
    }

    private static func string(_ attribute: String, of element: AXUIElement) -> String? {
        value(attribute, of: element) as? String
    }

    private static func url(_ attribute: String, of element: AXUIElement) -> URL? {
        switch value(attribute, of: element) {
        case let url as URL: url
        case let text as String: URL(string: text)
        default: nil
        }
    }
}
