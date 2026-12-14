import KeyboardShortcuts

/// A global shortcut as it is kept in an action's file: the key code and the modifiers
/// as Carbon counts them, the same numbers on every Mac.
struct ActionShortcut: Codable, Equatable, Hashable, Sendable {
    var keyCode: Int
    var modifiers: Int

    init(keyCode: Int, modifiers: Int) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    init(_ shortcut: KeyboardShortcuts.Shortcut) {
        keyCode = shortcut.carbonKeyCode
        modifiers = shortcut.carbonModifiers
    }

    var shortcut: KeyboardShortcuts.Shortcut {
        KeyboardShortcuts.Shortcut(carbonKeyCode: keyCode, carbonModifiers: modifiers)
    }
}
