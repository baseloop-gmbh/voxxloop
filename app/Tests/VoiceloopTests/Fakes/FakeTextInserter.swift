@testable import Voiceloop

@MainActor
final class FakeTextInserter: TextInserter {
    private let error: (any Error)?
    private(set) var inserted: [String] = []
    private(set) var methods: [InsertionMethod] = []

    init(error: (any Error)? = nil) {
        self.error = error
    }

    func insert(_ text: String, method: InsertionMethod) async throws {
        if let error { throw error }
        inserted.append(text)
        methods.append(method)
    }
}
