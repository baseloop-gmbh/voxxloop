import KeyboardShortcuts

/// Listens for the global dictation shortcut. Carbon hot keys need no permission and
/// the frontmost app does not receive the key press.
@MainActor
final class HotkeyMonitor {
    private var task: Task<Void, Never>?

    /// Calls `onToggle` on every key down of the dictation shortcut.
    func start(onToggle: @escaping @MainActor () async -> Void) {
        task?.cancel()
        task = Task {
            for await event in KeyboardShortcuts.events(for: .toggleDictation) where event == .keyDown {
                // Do not wait for the dictation to finish, so later key presses still arrive.
                Task { await onToggle() }
            }
        }
    }

    /// The shortcut as shown to the user, for example "⌃⌥D".
    var shortcutDescription: String? {
        KeyboardShortcuts.getShortcut(for: .toggleDictation)?.description
    }
}
