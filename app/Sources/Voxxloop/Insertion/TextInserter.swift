/// Puts text at the cursor of the frontmost app.
@MainActor
protocol TextInserter: Sendable {
    /// Called when recording starts, while the target app is frontmost.
    func prepareTarget()
    /// - Returns: How the text reached the app.
    @discardableResult
    func insert(_ text: String, method: InsertionMethod) async throws -> TextInsertion
    /// Pastes text exactly as given, with no space added and no capital changed: the
    /// result of a quick action that takes the place of the selection.
    func insertVerbatim(_ text: String) async throws
    /// Puts text on the clipboard for the user to paste by hand, when it cannot be
    /// inserted.
    func leaveOnClipboard(_ text: String)
}
