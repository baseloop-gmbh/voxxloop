import KeyboardShortcuts
import Observation

/// Listens for the quick action key and for the shortcuts some actions have of their
/// own. Follows the settings and the store, so a changed shortcut works at once.
@MainActor
final class QuickActionHotkeys {
    private let store: QuickActionStore
    private let onKey: @MainActor (KeyboardShortcuts.EventType) -> Void
    private let onRun: @MainActor (QuickAction.ID) -> Void
    private var listTask: Task<Void, Never>?
    private var tasks: [QuickAction.ID: (shortcut: ActionShortcut, task: Task<Void, Never>)] = [:]

    /// - Parameters:
    ///   - onKey: The quick action key went down or up.
    ///   - onRun: The shortcut of this action was pressed.
    init(
        store: QuickActionStore, onKey: @escaping @MainActor (KeyboardShortcuts.EventType) -> Void,
        onRun: @escaping @MainActor (QuickAction.ID) -> Void
    ) {
        self.store = store
        self.onKey = onKey
        self.onRun = onRun
    }

    func start() {
        if listTask == nil {
            // By name: follows the shortcut the user records in the settings.
            listTask = Task { [onKey] in
                for await event in KeyboardShortcuts.events(for: .quickActions) {
                    onKey(event)
                }
            }
        }
        withObservationTracking {
            register(store.actions)
        } onChange: { [weak self] in
            Task { @MainActor in self?.start() }
        }
    }

    private func register(_ actions: [QuickAction]) {
        let wanted = Dictionary(
            actions.compactMap { action in action.shortcut.map { (action.id, $0) } },
            uniquingKeysWith: { first, _ in first })
        for (id, entry) in tasks where wanted[id] != entry.shortcut {
            entry.task.cancel()
            tasks[id] = nil
        }
        for (id, shortcut) in wanted where tasks[id] == nil {
            let task = Task { [onRun] in
                for await event in KeyboardShortcuts.events(for: shortcut.shortcut) where event == .keyDown {
                    onRun(id)
                }
            }
            tasks[id] = (shortcut, task)
        }
        Log.hotkey.info("Quick action shortcuts: \(self.tasks.count, privacy: .public)")
    }
}
