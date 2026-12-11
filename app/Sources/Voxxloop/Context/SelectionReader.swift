import ApplicationServices

/// Reads the selected text of the focused element in the frontmost app through the
/// Accessibility API (`kAXSelectedTextAttribute`).
enum SelectionReader {
    /// How long to wait for an app that does not answer.
    private static let timeout: Float = 0.15

    @MainActor
    static func selectedText() -> SelectedText {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, timeout)

        var focused: CFTypeRef?
        guard
            AXUIElementCopyAttributeValue(systemWide, kAXFocusedUIElementAttribute as CFString, &focused)
                == .success,
            let focused, CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return .unknown }
        let element = unsafeDowncast(focused, to: AXUIElement.self)

        var value: CFTypeRef?
        switch AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &value) {
        case .success:
            return .text(value as? String ?? "")
        case .noValue:
            return .text("")
        default:
            return .unknown
        }
    }
}
