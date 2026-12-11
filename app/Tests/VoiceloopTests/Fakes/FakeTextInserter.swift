@testable import Voiceloop

@MainActor
final class FakeTextInserter: TextInserter {
    private let error: (any Error)?
    private(set) var inserted: [String] = []
    private(set) var methods: [InsertionMethod] = []
    private(set) var preparedCount = 0

    init(error: (any Error)? = nil) {
        self.error = error
    }

    func prepareTarget() {
        preparedCount += 1
    }

    func insert(_ text: String, method: InsertionMethod) async throws {
        if let error { throw error }
        inserted.append(text)
        methods.append(method)
    }
}
