import AppKit
import CoreGraphics
import KeyboardShortcuts

/// The keyboard of the action list on a real Mac: an event tap for as long as the list
/// is open.
@MainActor
final class SystemActionListKeys: ActionListKeys {
    private var tap: ActionListKeyTap?

    func start(onKey: @escaping @MainActor (ActionListKey) -> Void) -> Bool {
        stop()
        guard let shortcut = KeyboardShortcuts.getShortcut(for: .quickActions) else { return false }
        let modifiers = Self.eventFlags(for: shortcut.modifiers)
        // Pressed and released in one go: the selection was read meanwhile.
        guard !modifiers.isEmpty, ActionListKeyTap.areHeld(modifiers) else { return false }
        let tap = ActionListKeyTap(keyCode: shortcut.carbonKeyCode, modifiers: modifiers) { key in
            // The main queue keeps the keys in the order they were pressed.
            DispatchQueue.main.async {
                MainActor.assumeIsolated { onKey(key) }
            }
        }
        guard tap.start() else { return false }
        // Released while the tap was being set up: it will never see that.
        guard ActionListKeyTap.areHeld(modifiers) else {
            tap.stop()
            return false
        }
        self.tap = tap
        return true
    }

    func stop() {
        tap?.stop()
        tap = nil
    }

    /// The modifiers of a shortcut as an event tap sees them.
    static func eventFlags(for modifiers: NSEvent.ModifierFlags) -> CGEventFlags {
        var flags: CGEventFlags = []
        if modifiers.contains(.control) { flags.insert(.maskControl) }
        if modifiers.contains(.option) { flags.insert(.maskAlternate) }
        if modifiers.contains(.command) { flags.insert(.maskCommand) }
        if modifiers.contains(.shift) { flags.insert(.maskShift) }
        return flags
    }
}
