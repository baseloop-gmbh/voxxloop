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
            if let text = value as? String, !text.isEmpty {
                return .text(text)
            }
            return empty(in: element)
        case .noValue:
            return empty(in: element)
        default:
            return .unknown
        }
    }

    /// The roles of text fields. Their empty selection is believed: some apps copy the
    /// whole line on Cmd+C when nothing is selected.
    static let textFieldRoles: Set<String> = [
        kAXTextFieldRole as String, kAXTextAreaRole as String, kAXComboBoxRole as String,
    ]

    /// What an empty selection means, coming from an element of this role.
    static func emptySelection(role: String?) -> SelectedText {
        role.map(textFieldRoles.contains) == true ? .text("") : .notReported
    }

    private static func empty(in element: AXUIElement) -> SelectedText {
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        let result = emptySelection(role: role as? String)
        if result == .notReported {
            Log.dictation.info("No selection reported by \(role as? String ?? "unknown", privacy: .public)")
        }
        return result
    }
}
