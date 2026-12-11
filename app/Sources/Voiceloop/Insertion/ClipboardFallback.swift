import AppKit

/// Leaves text on the clipboard when it cannot be inserted, so the user can paste it by
/// hand. Not marked transient: clipboard managers may keep it.
enum ClipboardFallback {
    @MainActor
    static func leave(_ text: String, on pasteboard: NSPasteboard) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
