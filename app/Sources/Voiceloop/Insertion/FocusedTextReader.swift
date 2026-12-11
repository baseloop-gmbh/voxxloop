import ApplicationServices

/// Reads what is before the cursor in the focused text field of the frontmost app,
/// through the Accessibility API.
enum FocusedTextReader {
    /// How long to wait for an app that does not answer.
    private static let timeout: Float = 0.15

    @MainActor
    static func cursorContext() -> CursorContext {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, timeout)

        guard
            let focused = copyAttribute(kAXFocusedUIElementAttribute, of: systemWide),
            CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return .unknown }
        let element = unsafeDowncast(focused, to: AXUIElement.self)

        guard
            let rangeValue = copyAttribute(kAXSelectedTextRangeAttribute, of: element),
            CFGetTypeID(rangeValue) == AXValueGetTypeID()
        else { return .unknown }
        var selection = CFRange()
        guard AXValueGetValue(unsafeDowncast(rangeValue, to: AXValue.self), .cfRange, &selection) else {
            return .unknown
        }
        guard selection.location > 0 else { return .atStart }

        if let character = characterBefore(selection.location, in: element) {
            return .after(character)
        }
        return .unknown
    }

    /// The character before the UTF-16 offset `location`.
    private static func characterBefore(_ location: CFIndex, in element: AXUIElement) -> Character? {
        var range = CFRange(location: location - 1, length: 1)
        if let rangeValue = AXValueCreate(.cfRange, &range) {
            var result: CFTypeRef?
            let error = AXUIElementCopyParameterizedAttributeValue(
                element, kAXStringForRangeParameterizedAttribute as CFString, rangeValue, &result)
            if error == .success, let string = result as? String, let character = string.last {
                return character
            }
        }

        // Not every app supports the parameterised attribute; fall back to the whole value.
        guard let value = copyAttribute(kAXValueAttribute, of: element) as? String else { return nil }
        let utf16 = value.utf16
        guard location <= utf16.count,
            let end = utf16.index(utf16.startIndex, offsetBy: location, limitedBy: utf16.endIndex),
            let index = String.Index(end, within: value), index > value.startIndex
        else { return nil }
        return value[value.index(before: index)]
    }

    private static func copyAttribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }
}
