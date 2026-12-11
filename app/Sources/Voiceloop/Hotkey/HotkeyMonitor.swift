import KeyboardShortcuts
import Observation

/// Listens for the global dictation shortcut. Carbon hot keys need no permission and
/// the frontmost app does not receive the key press.
@MainActor
@Observable
final class HotkeyMonitor {
    /// The shortcut as shown to the user, for example "⌥Space", or `nil` if none is set.
    private(set) var shortcutDescription: String?

    @ObservationIgnored private var task: Task<Void, Never>?

    init() {
        refresh()
    }

    /// Calls `onToggle` on every key down of the dictation shortcut.
    func start(onToggle: @escaping @MainActor () async -> Void) {
        task?.cancel()
        task = Task {
            for await event in KeyboardShortcuts.events(for: .dictation) where event == .keyDown {
                // Do not wait for the dictation to finish, so later key presses still arrive.
                Task { await onToggle() }
            }
        }
    }

    /// Re-reads the shortcut after the user changed it.
    func refresh() {
        shortcutDescription = KeyboardShortcuts.getShortcut(for: .dictation)?.description
    }
}
