import Carbon.HIToolbox
import CoreGraphics

/// Posts Cmd+V to the frontmost app. Needs Accessibility access.
enum PasteKeystroke {
    /// Returns `false` if the events could not be created.
    @MainActor
    static func post() -> Bool {
        let source = CGEventSource(stateID: .combinedSessionState)
        let key = KeyCodeLookup.keyCode(for: "v") ?? CGKeyCode(kVK_ANSI_V)
        guard
            let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false)
        else { return false }
        down.flags = .maskCommand
        up.flags = .maskCommand
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }
}
