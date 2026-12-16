import AppKit

/// Reads the clipboard and the selection of the frontmost app. The clipboard is read
/// first, because the Cmd+C fallback for the selection replaces it for a moment.
@MainActor
final class SystemContextCapture: ContextCapture {
    private let pasteboard: NSPasteboard

    init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    func isStillSelected(_ selection: String) -> Bool {
        switch SelectionReader.selectedText() {
        case .text(let text):
            let current = text.trimmingCharacters(in: .whitespacesAndNewlines)
            // The captured selection may have been cut to the context limit.
            return !current.isEmpty && current.hasPrefix(selection)
        case .unknown, .notReported:
            return true
        }
    }

    func capture(_ options: ContextOptions) async -> CapturedContext {
        // A password field has focus: its content must not leave the app.
        guard !options.isOff, !SecureInput.isEnabled else { return .empty }
        let start = ContinuousClock.now

        let clipboard = options.useClipboard ? ClipboardReader.text(on: pasteboard) : nil
        var selection: String?
        if options.useSelection {
            switch SelectionReader.selectedText() {
            case .text(let text):
                selection = text
            case .unknown, .notReported:
                // Only when Accessibility cannot tell, which includes text that is not
                // in a text field, such as a web page. A text field that reports an
                // empty selection is believed: some apps copy the whole line on Cmd+C
                // instead.
                // An app the user did not allow would never get the Cmd+C.
                if AccessibilityPermission.deniedTarget == nil {
                    selection = await CopiedSelection.read(from: pasteboard)
                }
            }
        }

        let context = CapturedContext.make(selection: selection, clipboard: clipboard)
        Log.timing("context capture", since: start)
        Log.dictation.info(
            "Context: selection \(context.selection?.count ?? 0, privacy: .public), clipboard \(context.clipboard?.count ?? 0, privacy: .public) characters"
        )
        return context
    }
}
