@testable import Voxxloop

@MainActor
final class FakeActionListKeys: ActionListKeys {
    /// Whether the modifiers of the quick action key are still down when the list would
    /// open. `false`: pressed and released in one go.
    var opens = true
    private(set) var isWatching = false

    func start(onKey: @escaping @MainActor (ActionListKey) -> Void) -> Bool {
        guard opens else { return false }
        isWatching = true
        return true
    }

    func stop() {
        isWatching = false
    }
}
