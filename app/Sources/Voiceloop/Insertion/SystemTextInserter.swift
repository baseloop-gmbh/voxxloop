import AppKit

/// Inserts dictated text into the frontmost app: adds a space if the text would stick
/// to the word before the cursor, then pastes or types it.
@MainActor
final class SystemTextInserter: TextInserter {
    /// Longer text is pasted even in terminals: typing it would take too long. A first
    /// guess, to be measured (SPEC section 6).
    static let maxTypedLength = 2_000

    private let paster: PasteboardTextInserter
    private let typer: KeystrokeTextInserter
    private let pasteboard: NSPasteboard
    private let cursorContext: @MainActor () -> CursorContext
    private let isSecureInputEnabled: @MainActor () -> Bool

    init(
        paster: PasteboardTextInserter = PasteboardTextInserter(),
        typer: KeystrokeTextInserter = KeystrokeTextInserter(),
        pasteboard: NSPasteboard = .general,
        cursorContext: @escaping @MainActor () -> CursorContext = { FocusedTextReader.cursorContext() },
        isSecureInputEnabled: @escaping @MainActor () -> Bool = { SecureInput.isEnabled }
    ) {
        self.paster = paster
        self.typer = typer
        self.pasteboard = pasteboard
        self.cursorContext = cursorContext
        self.isSecureInputEnabled = isSecureInputEnabled
    }

    func insert(_ text: String, method: InsertionMethod) async throws {
        guard !isSecureInputEnabled() else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Secure input is on, text left on the pasteboard")
            throw TextInserterError.secureInput
        }

        // Terminals do not report what is before the cursor. A space is needed after
        // text pasted into the prompt and harmless at an empty one.
        let needsSpace = LeadingSpace.isNeeded(
            before: text, context: cursorContext(), whenUnknown: method == .type)
        let spaced = needsSpace ? " " + text : text

        switch method {
        case .type where spaced.count <= Self.maxTypedLength:
            try await typer.insert(spaced)
        case .type, .paste:
            try await paster.insert(spaced)
        }
    }
}
