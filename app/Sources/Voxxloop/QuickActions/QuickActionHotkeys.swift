import KeyboardShortcuts
import Observation

/// Listens for the shortcuts of the quick actions. Follows the store, so a shortcut set
/// or changed in the settings works at once.
@MainActor
final class QuickActionHotkeys {
    private let store: QuickActionStore
    private let onRun: @MainActor (QuickAction.ID) -> Void
    private var tasks: [QuickAction.ID: (shortcut: ActionShortcut, task: Task<Void, Never>)] = [:]

    init(store: QuickActionStore, onRun: @escaping @MainActor (QuickAction.ID) -> Void) {
        self.store = store
        self.onRun = onRun
    }

    func start() {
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
