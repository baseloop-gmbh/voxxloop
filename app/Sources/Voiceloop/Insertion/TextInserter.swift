/// Puts text at the cursor of the frontmost app.
@MainActor
protocol TextInserter: Sendable {
    func insert(_ text: String, method: InsertionMethod) async throws
}
