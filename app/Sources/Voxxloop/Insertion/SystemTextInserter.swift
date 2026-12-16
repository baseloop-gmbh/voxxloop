import AppKit

/// Inserts dictated text into the frontmost app: adds a space if the text would stick
/// to the word before the cursor, then pastes or types it.
@MainActor
final class SystemTextInserter: TextInserter {
    /// Longer text is pasted even in terminals: typing it would take too long. Measured
    /// by hand with the test matrix in docs/TESTING.md.
    static let maxTypedLength = 2_000

    /// Apps that turn a paste outside a text field into something else: Finder makes a
    /// text file from pasted text on the desktop or in a folder. Here text goes only
    /// into a confirmed text field.
    nonisolated static let textFieldOnlyApps: Set<String> = ["com.apple.finder"]

    private let paster: PasteboardTextInserter
    private let typer: KeystrokeTextInserter
    private let pasteboard: NSPasteboard
    private let cursorContext: @MainActor () -> CursorContext
    private let focusState: @MainActor () -> FocusState
    private let wakeTarget: @MainActor () -> Void
    private let isSecureInputEnabled: @MainActor () -> Bool
    private let isAccessibilityGranted: @MainActor () -> Bool
    private let deniedTarget: @MainActor () -> String?
    private let insertIntoOwnWindow: @MainActor (String) -> Bool
    private let focusedAppBundleID: @MainActor () -> String?
    private let revealFocus: @MainActor () async -> RevealedFocus?

    /// - Parameters:
    ///   - deniedTarget: The name of the app with the focus, if the user did not allow
    ///     voxxloop to control it.
    ///   - insertIntoOwnWindow: Puts the text into voxxloop's own window, if it has the
    ///     focus and keystrokes would not reach it.
    init(
        paster: PasteboardTextInserter = PasteboardTextInserter(),
        typer: KeystrokeTextInserter = KeystrokeTextInserter(),
        pasteboard: NSPasteboard = .general,
        cursorContext: @escaping @MainActor () -> CursorContext = { FocusedTextReader.cursorContext() },
        focusState: @escaping @MainActor () -> FocusState = { FocusedTextReader.focusState() },
        wakeTarget: @escaping @MainActor () -> Void = { TargetAppAccessibility.wakeFrontmostApp() },
        isSecureInputEnabled: @escaping @MainActor () -> Bool = { SecureInput.isEnabled },
        isAccessibilityGranted: @escaping @MainActor () -> Bool = { AccessibilityPermission.isGranted },
        deniedTarget: @escaping @MainActor () -> String? = { AccessibilityPermission.deniedTarget },
        insertIntoOwnWindow: @escaping @MainActor (String) -> Bool = { text in
            OwnTextView.focused.map { OwnTextView.insert(text, into: $0) } ?? false
        },
        focusedAppBundleID: @escaping @MainActor () -> String? = { FocusedTextReader.focusedAppBundleID() },
        revealFocus: @escaping @MainActor () async -> RevealedFocus? = { await EnhancedAccessibility.revealFocus() }
    ) {
        self.paster = paster
        self.typer = typer
        self.pasteboard = pasteboard
        self.cursorContext = cursorContext
        self.focusState = focusState
        self.wakeTarget = wakeTarget
        self.isSecureInputEnabled = isSecureInputEnabled
        self.isAccessibilityGranted = isAccessibilityGranted
        self.deniedTarget = deniedTarget
        self.insertIntoOwnWindow = insertIntoOwnWindow
        self.focusedAppBundleID = focusedAppBundleID
        self.revealFocus = revealFocus
    }

    func prepareTarget() {
        wakeTarget()
    }

    func leaveOnClipboard(_ text: String) {
        ClipboardFallback.leave(text, on: pasteboard)
    }

    @discardableResult
    func insert(_ text: String, method: InsertionMethod) async throws -> TextInsertion {
        try await insert(text, method: method, adjusting: true)
    }

    func insertVerbatim(_ text: String) async throws {
        _ = try await insert(text, method: .paste, adjusting: false)
    }

    /// - Parameter adjusting: Fit the text to what is before the cursor: a space after a
    ///   word, a small letter in the middle of a sentence.
    private func insert(_ text: String, method: InsertionMethod, adjusting: Bool) async throws -> TextInsertion {
        guard !isSecureInputEnabled() else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Secure input is on, text left on the pasteboard")
            throw TextInserterError.secureInput
        }

        // macOS would drop the paste or the keystrokes without an error.
        if let app = deniedTarget() {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("The frontmost app is not allowed, text left on the pasteboard")
            throw TextInserterError.appNotAllowed(app)
        }

        // With nothing focused, a paste or keystrokes would go nowhere and the text would
        // be lost.
        var focus = focusState()
        // Some apps, such as the new Teams, describe their text field only on request.
        var revealed: RevealedFocus?
        if focus == .nothing, let found = await revealFocus() {
            revealed = found
            focus = found.state
        }
        defer { revealed?.restore() }
        guard focus != .nothing else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Nothing focused, text left on the pasteboard")
            throw TextInserterError.noFocusedField
        }
        if focus != .textInput, let app = focusedAppBundleID(), Self.textFieldOnlyApps.contains(app) {
            ClipboardFallback.leave(text, on: pasteboard)
            // Without Accessibility the focus is unknown: say what is really missing.
            guard isAccessibilityGranted() else {
                Log.insertion.info("Accessibility not granted, text left on the pasteboard")
                throw TextInserterError.accessibilityNotGranted
            }
            Log.insertion.info("No text field in \(app, privacy: .public), text left on the pasteboard")
            throw TextInserterError.noFocusedField
        }

        // Terminals do not report what is before the cursor. A space is needed after
        // text pasted into the prompt and harmless at an empty one.
        var spaced = text
        if adjusting {
            let context = revealed?.context ?? cursorContext()
            let continued = SentenceStart.adjust(text, after: context)
            let needsSpace = LeadingSpace.isNeeded(before: continued, context: context, whenUnknown: method == .type)
            spaced = needsSpace ? " " + continued : continued
        }

        if insertIntoOwnWindow(spaced) {
            Log.insertion.info("Inserted into voxxloop's own window")
            return .pasted
        }

        switch method {
        case .type where spaced.count <= Self.maxTypedLength:
            try await typer.insert(spaced)
            return .typed(characters: spaced.count)
        case .type:
            // Still one line: a shell without bracketed paste runs every pasted line.
            try await paster.insert(SingleLine.make(spaced), keepOnPasteboard: focus != .textInput)
            return .pastedInsteadOfTyped
        case .paste:
            // Restore the user's clipboard only when the paste surely reached a text
            // field; otherwise the dictation stays retrievable with Cmd+V.
            try await paster.insert(spaced, keepOnPasteboard: focus != .textInput)
            return .pasted
        }
    }
}
