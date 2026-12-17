@testable import Voxxloop

@MainActor
final class FakeDictationTargetReader: DictationTargetReader {
    private let result: DictationTarget?
    private(set) var count = 0

    init(_ result: DictationTarget?) {
        self.result = result
    }

    func target() async -> DictationTarget? {
        count += 1
        return result
    }
}
