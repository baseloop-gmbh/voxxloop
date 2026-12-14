import Carbon.HIToolbox
import CoreGraphics

/// Posts Cmd plus a letter (V to paste, C to copy, Z to undo) or a single key to the
/// frontmost app. Needs Accessibility access.
enum CommandKeystroke {
    /// Set as the source user data of every event posted here, so voxxloop's own Fn key
    /// tap can tell them from the user's typing: a Cmd+C sent while Fn is still held
    /// must not count as Fn being used as a modifier.
    static let marker: Int64 = 0x766F_7878

    /// Returns `false` if the events could not be created.
    /// - Parameter shift: Hold Shift as well, as in Shift-Cmd-Z to redo.
    @MainActor
    static func post(_ letter: Character, shift: Bool = false) -> Bool {
        guard let key = KeyCodeLookup.keyCode(for: letter) ?? fallbackKeyCode(for: letter) else { return false }
        return post(key: key, flags: shift ? [.maskCommand, .maskShift] : .maskCommand)
    }

    /// Posts one key without Command, such as the right arrow.
    @MainActor
    static func post(key: CGKeyCode, flags: CGEventFlags = []) -> Bool {
        let source = CGEventSource(stateID: .combinedSessionState)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
            let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false)
        else { return false }
        down.flags = flags
        up.flags = flags
        down.setIntegerValueField(.eventSourceUserData, value: marker)
        up.setIntegerValueField(.eventSourceUserData, value: marker)
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
        return true
    }

    /// The key on a US layout, if the current layout has no key for the letter.
    private static func fallbackKeyCode(for letter: Character) -> CGKeyCode? {
        switch letter {
        case "v": CGKeyCode(kVK_ANSI_V)
        case "c": CGKeyCode(kVK_ANSI_C)
        case "z": CGKeyCode(kVK_ANSI_Z)
        default: nil
        }
    }
}
