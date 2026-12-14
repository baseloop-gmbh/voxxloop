@testable import Voxxloop

@MainActor
final class FakeActionListKeys: ActionListKeys {
    private(set) var isWatching = false

    func start(onKey: @escaping @MainActor (ActionListKey) -> Void) {
        isWatching = true
    }

    func stop() {
        isWatching = false
    }
}
