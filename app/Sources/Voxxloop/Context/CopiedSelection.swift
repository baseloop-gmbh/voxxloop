import AppKit

/// The fallback for apps that do not report their selection through Accessibility:
/// sends Cmd+C, reads what arrives on the pasteboard and puts the old content back
/// (SPEC section 3, `ContextCapture`).
enum CopiedSelection {
    /// How long to wait for the app to copy. Nothing arriving means nothing selected.
    static let wait: Duration = .milliseconds(250)
    private static let pollInterval: Duration = .milliseconds(20)

    @MainActor
    static func read(from pasteboard: NSPasteboard) async -> String? {
        let snapshot = PasteboardSnapshot(of: pasteboard)
        let before = pasteboard.changeCount
        guard CommandKeystroke.post("c") else { return nil }

        let clock = ContinuousClock()
        let deadline = clock.now + wait
        while pasteboard.changeCount == before, clock.now < deadline {
            try? await Task.sleep(for: pollInterval)
        }
        guard pasteboard.changeCount != before else { return nil }

        let text = pasteboard.string(forType: .string)
        snapshot.restore(to: pasteboard)
        return text
    }
}
