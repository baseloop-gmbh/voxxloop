/// Puts text at the cursor of the frontmost app.
@MainActor
protocol TextInserter: Sendable {
    /// Called when recording starts, while the target app is frontmost.
    func prepareTarget()
    func insert(_ text: String, method: InsertionMethod) async throws
}
