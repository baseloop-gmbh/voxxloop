import KeyboardShortcuts

/// Listens for the overlay's keys while they apply, and gives them back to the frontmost
/// app when they do not.
@MainActor
final class QuickActionKeyMonitor {
    private var tasks: [QuickActionKey: Task<Void, Never>] = [:]
    private let onKey: @MainActor (QuickActionKey) -> Void

    init(onKey: @escaping @MainActor (QuickActionKey) -> Void) {
        self.onKey = onKey
    }

    func activate(_ keys: Set<QuickActionKey>) {
        for (key, task) in tasks where !keys.contains(key) {
            task.cancel()
            tasks[key] = nil
        }
        for key in keys where tasks[key] == nil {
            tasks[key] = Task { [onKey] in
                for await event in KeyboardShortcuts.events(for: key.shortcut) where event == .keyDown {
                    onKey(key)
                }
            }
        }
    }
}
