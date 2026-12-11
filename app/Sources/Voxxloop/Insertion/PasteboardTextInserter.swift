import AppKit

/// Inserts text by putting it on the pasteboard, posting Cmd+V and then restoring
/// what was on the pasteboard before, unless asked to keep the text there.
@MainActor
final class PasteboardTextInserter {
    private let pasteboard: NSPasteboard
    private let restoreDelay: Duration
    private let isAccessibilityGranted: @MainActor () -> Bool
    private let postPaste: @MainActor () -> Bool

    /// - Parameters:
    ///   - restoreDelay: How long the target app gets to read the pasteboard. Some
    ///     Electron apps read it late.
    init(
        pasteboard: NSPasteboard = .general,
        restoreDelay: Duration = .milliseconds(500),
        isAccessibilityGranted: @escaping @MainActor () -> Bool = { AccessibilityPermission.isGranted },
        postPaste: @escaping @MainActor () -> Bool = { CommandKeystroke.post("v") }
    ) {
        self.pasteboard = pasteboard
        self.restoreDelay = restoreDelay
        self.isAccessibilityGranted = isAccessibilityGranted
        self.postPaste = postPaste
    }

    /// - Parameter keepOnPasteboard: Leave the text on the pasteboard afterwards, for
    ///   when it is not certain that the paste reached a text field.
    func insert(_ text: String, keepOnPasteboard: Bool = false) async throws {
        guard isAccessibilityGranted() else {
            // Without Accessibility the paste cannot be posted. Leave the text where the
            // user can paste it by hand, and do not mark it transient.
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Accessibility not granted, text left on the pasteboard")
            throw TextInserterError.accessibilityNotGranted
        }

        let start = ContinuousClock.now
        if keepOnPasteboard {
            ClipboardFallback.leave(text, on: pasteboard)
            guard postPaste() else { throw TextInserterError.pasteFailed }
            Log.timing("insertion", since: start, logger: Log.insertion)
            Log.insertion.info("No text field confirmed, text kept on the pasteboard")
            return
        }
        let snapshot = PasteboardSnapshot(of: pasteboard)
        PasteboardSnapshot.writeTransient(text, to: pasteboard)
        let ownChangeCount = pasteboard.changeCount

        guard postPaste() else {
            snapshot.restore(to: pasteboard)
            throw TextInserterError.pasteFailed
        }
        Log.timing("insertion", since: start, logger: Log.insertion)

        try? await Task.sleep(for: restoreDelay)
        // If something else wrote to the pasteboard meanwhile, keep that.
        if pasteboard.changeCount == ownChangeCount {
            snapshot.restore(to: pasteboard)
        } else {
            Log.insertion.info("Pasteboard changed during insertion, not restoring")
        }
    }
}
