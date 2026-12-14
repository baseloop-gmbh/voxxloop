@testable import Voxxloop

@MainActor
final class FakeTextInserter: TextInserter {
    private let error: (any Error)?
    private(set) var inserted: [String] = []
    private(set) var methods: [InsertionMethod] = []
    private(set) var preparedCount = 0
    private(set) var leftOnClipboard: [String] = []
    private(set) var insertedVerbatim: [String] = []
    /// What `insert` reports for typed text: as many characters as the text has, plus
    /// this many, as if a space had been added.
    var extraTypedCharacters = 0

    init(error: (any Error)? = nil) {
        self.error = error
    }

    func prepareTarget() {
        preparedCount += 1
    }

    func leaveOnClipboard(_ text: String) {
        leftOnClipboard.append(text)
    }

    @discardableResult
    func insert(_ text: String, method: InsertionMethod) async throws -> TextInsertion {
        if let error { throw error }
        inserted.append(text)
        methods.append(method)
        return method == .type ? .typed(characters: text.count + extraTypedCharacters) : .pasted
    }

    func insertVerbatim(_ text: String) async throws {
        if let error { throw error }
        insertedVerbatim.append(text)
    }
}
