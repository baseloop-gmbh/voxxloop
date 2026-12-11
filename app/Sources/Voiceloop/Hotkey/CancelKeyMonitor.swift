import KeyboardShortcuts

/// Takes the Escape key while a dictation records or transcribes, and cancels it. At
/// other times Escape belongs to the frontmost app.
@MainActor
final class CancelKeyMonitor {
    private static let escape = KeyboardShortcuts.Shortcut(.escape)
    private var task: Task<Void, Never>?

    func activate(onCancel: @escaping @MainActor () async -> Void) {
        guard task == nil else { return }
        task = Task {
            for await event in KeyboardShortcuts.events(for: Self.escape) where event == .keyDown {
                await onCancel()
            }
        }
    }

    func deactivate() {
        task?.cancel()
        task = nil
    }
}
