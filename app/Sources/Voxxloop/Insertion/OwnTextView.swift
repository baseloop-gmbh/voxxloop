import AppKit

/// The text field with the focus in one of voxxloop's own windows, such as the practice
/// field of the setup guide. With access to chosen apps only, macOS does not let voxxloop
/// send keystrokes to itself either, as it is not on its own list; the text goes into the
/// field directly.
@MainActor
enum OwnTextView {
    /// `nil` if another app is in front, or if keystrokes work anyway.
    static var focused: NSTextView? {
        guard NSApplication.shared.isActive, AccessibilityPermission.access == .chosenApps else { return nil }
        return NSApplication.shared.keyWindow?.firstResponder as? NSTextView
    }

    /// Replaces the selection, as a paste does, and as one step for undo.
    /// - Returns: `false` if the field does not take text.
    static func insert(_ text: String, into view: NSTextView) -> Bool {
        guard view.isEditable else { return false }
        view.breakUndoCoalescing()
        view.insertText(text, replacementRange: view.selectedRange())
        view.breakUndoCoalescing()
        return true
    }
}
