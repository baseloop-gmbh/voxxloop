import CoreGraphics

/// Posts a piece of text as one synthetic key press. Needs Accessibility access.
enum UnicodeKeystroke {
    /// Returns `false` if the events could not be created.
    @MainActor
    static func post(_ text: String) -> Bool {
        let units = Array(text.utf16)
        let source = CGEventSource(stateID: .combinedSessionState)
        guard
            let down = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: false)
        else { return false }
        for event in [down, up] {
            // Modifiers still held from the hotkey must not turn the text into shortcuts.
            event.flags = []
            event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
        }
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }
}
