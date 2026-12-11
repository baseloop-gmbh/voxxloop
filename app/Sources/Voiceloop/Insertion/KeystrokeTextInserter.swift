import AppKit

/// Inserts text by typing it with synthetic key events, a few characters at a time.
@MainActor
final class KeystrokeTextInserter {
    private let pasteboard: NSPasteboard
    private let chunkDelay: Duration
    private let isAccessibilityGranted: @MainActor () -> Bool
    private let postChunk: @MainActor (String) -> Bool

    /// - Parameter chunkDelay: Pause between key events, so the target app keeps up.
    init(
        pasteboard: NSPasteboard = .general,
        chunkDelay: Duration = .milliseconds(4),
        isAccessibilityGranted: @escaping @MainActor () -> Bool = { AccessibilityPermission.isGranted },
        postChunk: @escaping @MainActor (String) -> Bool = { UnicodeKeystroke.post($0) }
    ) {
        self.pasteboard = pasteboard
        self.chunkDelay = chunkDelay
        self.isAccessibilityGranted = isAccessibilityGranted
        self.postChunk = postChunk
    }

    func insert(_ text: String) async throws {
        guard isAccessibilityGranted() else {
            ClipboardFallback.leave(text, on: pasteboard)
            Log.insertion.info("Accessibility not granted, text left on the pasteboard")
            throw TextInserterError.accessibilityNotGranted
        }

        let start = ContinuousClock.now
        let chunks = TypingChunks.split(text)
        for (index, chunk) in chunks.enumerated() {
            if index > 0 {
                try? await Task.sleep(for: chunkDelay)
            }
            guard postChunk(chunk) else { throw TextInserterError.typingFailed }
        }
        Log.timing("typing", since: start, logger: Log.insertion)
    }
}
