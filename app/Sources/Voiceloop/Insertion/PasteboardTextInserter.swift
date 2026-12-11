import AppKit

/// Inserts text by putting it on the pasteboard, posting Cmd+V and then restoring
/// what was on the pasteboard before.
@MainActor
final class PasteboardTextInserter: TextInserter {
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
        postPaste: @escaping @MainActor () -> Bool = { PasteKeystroke.post() }
    ) {
        self.pasteboard = pasteboard
        self.restoreDelay = restoreDelay
        self.isAccessibilityGranted = isAccessibilityGranted
        self.postPaste = postPaste
    }

    func insert(_ text: String) async throws {
        guard isAccessibilityGranted() else {
            // Without Accessibility the paste cannot be posted. Leave the text where the
            // user can paste it by hand, and do not mark it transient.
            pasteboard.clearContents()
            pasteboard.setString(text, forType: .string)
            Log.insertion.info("Accessibility not granted, text left on the pasteboard")
            throw TextInserterError.accessibilityNotGranted
        }

        let start = ContinuousClock.now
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
