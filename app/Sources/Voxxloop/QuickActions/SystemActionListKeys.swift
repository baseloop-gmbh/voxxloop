import AppKit
import KeyboardShortcuts

/// The keys of the action list on a real Mac: global hot keys that exist only while the
/// list is open, the way Escape is taken during a recording. Every other key goes on to
/// the frontmost app.
@MainActor
final class SystemActionListKeys: ActionListKeys {
    /// The keys and what they do. None needs a modifier: the list stays open after the
    /// quick action key is let go.
    static let keys: [(key: KeyboardShortcuts.Key, meaning: ActionListKey)] = [
        (.downArrow, .next), (.upArrow, .previous), (.return, .run), (.keypadEnter, .run), (.escape, .escape),
        (.one, .digit(1)), (.two, .digit(2)), (.three, .digit(3)), (.four, .digit(4)), (.five, .digit(5)),
        (.six, .digit(6)), (.seven, .digit(7)), (.eight, .digit(8)), (.nine, .digit(9)),
    ]

    private var tasks: [Task<Void, Never>] = []

    func start(onKey: @escaping @MainActor (ActionListKey) -> Void) {
        stop()
        for shortcut in Self.shortcuts(held: KeyboardShortcuts.getShortcut(for: .quickActions)?.modifiers ?? []) {
            tasks.append(
                Task {
                    for await event in KeyboardShortcuts.events(for: shortcut.shortcut) where event == .keyDown {
                        onKey(shortcut.meaning)
                    }
                })
        }
    }

    func stop() {
        for task in tasks {
            task.cancel()
        }
        tasks = []
    }

    /// Every key twice: on its own, and with the modifiers of the quick action key, for
    /// a user who has not let go of them yet. Otherwise that key press would reach the
    /// app and, as an arrow key, lose the selection.
    static func shortcuts(
        held: NSEvent.ModifierFlags
    ) -> [(shortcut: KeyboardShortcuts.Shortcut, meaning: ActionListKey)] {
        let variants: [NSEvent.ModifierFlags] = held.isEmpty ? [[]] : [[], held]
        return variants.flatMap { modifiers in
            keys.map { (KeyboardShortcuts.Shortcut($0.key, modifiers: modifiers), $0.meaning) }
        }
    }
}
