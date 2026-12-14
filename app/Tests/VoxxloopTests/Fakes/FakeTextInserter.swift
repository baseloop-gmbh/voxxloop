@testable import Voxxloop

@MainActor
final class FakeTextInserter: TextInserter {
    private let error: (any Error)?
    private(set) var inserted: [String] = []
    private(set) var methods: [InsertionMethod] = []
    private(set) var preparedCount = 0
    private(set) var leftOnClipboard: [String] = []
    private(set) var insertedVerbatim: [String] = []

    init(error: (any Error)? = nil) {
        self.error = error
    }

    func prepareTarget() {
        preparedCount += 1
    }

    func leaveOnClipboard(_ text: String) {
        leftOnClipboard.append(text)
    }

    func insert(_ text: String, method: InsertionMethod) async throws {
        if let error { throw error }
        inserted.append(text)
        methods.append(method)
    }

    func insertVerbatim(_ text: String) async throws {
        if let error { throw error }
        insertedVerbatim.append(text)
    }
}
