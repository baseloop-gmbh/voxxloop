import AppKit

/// Inserts dictated text into the frontmost app: adds a space if the text would stick
/// to the word before the cursor, then pastes or types it.
@MainActor
final class SystemTextInserter: TextInserter {
    /// Longer text is pasted even in terminals: typing it would take too long. Measured
    /// by hand with the test matrix in docs/TESTING.md.
    static let maxTypedLength = 2_000

    private let paster: PasteboardTextInserter
    private let typer: KeystrokeTextInserter
    private let pasteboard: NSPasteboard
    private let cursorContext: @MainActor () -> CursorContext
    private let focusState: @MainActor () -> FocusState
    private let wakeTarget: @MainActor () -> Void
    private let isSecureInputEnabled: @MainActor () -> Bool

    init(
        paster: PasteboardTextInserter = PasteboardTextInserter(),
        typer: KeystrokeTextInserter = KeystrokeTextInserter(),
        pasteboard: NSPasteboard = .general,
        cursorContext: @escaping @MainActor () -> CursorContext = { FocusedTextReader.cursorContext() },
        focusState: @escaping @MainActor () -> FocusState = { FocusedTextReader.focusState() },
        wakeTarget: @escaping @MainActor () -> Void = { TargetAppAccessibility.wakeFrontmostApp() },
        isSecureInputEnabled: @escaping @MainActor () -> Bool = { SecureInput.isEnabled }
    ) {
        self.paster = paster
        self.typer = typer
        self.pasteboard = pasteboard
        self.cursorContext = cursorContext
        self.focusState = focusState
        self.wakeTarget = wakeTarget
        self.isSecureInputEnabled = isSecureInputEnabled
    }

    func prepareTarget() {
        wakeTarget()
    }

    func leaveOnClipboard(_ text: String) {
        ClipboardFallback.leave(text, on: pasteboard)
    }

    func insert(_ text: String, method: InsertionMethod) async throws {
        guard !isSecureInputEnabled() else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Secure input is on, text left on the pasteboard")
            throw TextInserterError.secureInput
        }

        // With nothing focused, a paste or keystrokes would go nowhere and the text would
        // be lost.
        let focus = focusState()
        guard focus != .nothing else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Nothing focused, text left on the pasteboard")
            throw TextInserterError.noFocusedField
        }

        // Terminals do not report what is before the cursor. A space is needed after
        // text pasted into the prompt and harmless at an empty one.
        let context = cursorContext()
        let continued = SentenceStart.adjust(text, after: context)
        let needsSpace = LeadingSpace.isNeeded(before: continued, context: context, whenUnknown: method == .type)
        let spaced = needsSpace ? " " + continued : continued

        switch method {
        case .type where spaced.count <= Self.maxTypedLength:
            try await typer.insert(spaced)
        case .type:
            // Still one line: a shell without bracketed paste runs every pasted line.
            try await paster.insert(SingleLine.make(spaced), keepOnPasteboard: focus != .textInput)
        case .paste:
            // Restore the user's clipboard only when the paste surely reached a text
            // field; otherwise the dictation stays retrievable with Cmd+V.
            try await paster.insert(spaced, keepOnPasteboard: focus != .textInput)
        }
    }
}
