/// Inserts dictated text into the frontmost app: adds a space if the text would stick
/// to the word before the cursor, then pastes it.
@MainActor
final class SystemTextInserter: TextInserter {
    private let paster: PasteboardTextInserter
    private let cursorContext: @MainActor () -> CursorContext

    init(
        paster: PasteboardTextInserter = PasteboardTextInserter(),
        cursorContext: @escaping @MainActor () -> CursorContext = { FocusedTextReader.cursorContext() }
    ) {
        self.paster = paster
        self.cursorContext = cursorContext
    }

    func insert(_ text: String) async throws {
        let needsSpace = LeadingSpace.isNeeded(before: text, context: cursorContext(), whenUnknown: false)
        try await paster.insert(needsSpace ? " " + text : text)
    }
}
