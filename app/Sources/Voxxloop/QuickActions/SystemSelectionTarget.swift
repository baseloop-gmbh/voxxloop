import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// The selection of the frontmost app, through the Accessibility API where the app
/// supports it and through keystrokes where it does not.
@MainActor
final class SystemSelectionTarget: SelectionTarget {
    /// How long to wait for an app that does not answer.
    private static let timeout: Float = 0.15

    private var app: pid_t?
    private var element: AXUIElement?
    private var selection: CFRange?
    private var role: String?
    private(set) var isReadOnly = false
    /// How long an app gets to act on the arrow key that moves behind the selection.
    private static let keystrokeDelay: Duration = .milliseconds(60)
    /// Delete keys go out in groups with a pause between them, so the app keeps up, as
    /// typed text does.
    private static let deleteGroup = 10
    private static let deleteGroupDelay: Duration = .milliseconds(4)
    /// How much of a text's end is compared with what is before the cursor, and how
    /// short an end still says something.
    static let comparedEnd = 12
    static let shortestComparedEnd = 6

    func remember() {
        app = NSWorkspace.shared.frontmostApplication?.processIdentifier
        element = Self.focusedElement()
        selection = element.flatMap(Self.selectedRange(of:))
        role = element.flatMap { Self.copyAttribute(kAXRoleAttribute, of: $0) as? String }
        // A selection was read, and the element says there is none: it is not a text
        // field, and the text was copied from it. That is text to read, not to edit.
        isReadOnly = SelectionReader.selectedText() == .notReported
        Log.insertion.info(
            "Target: role \(self.role ?? "unknown", privacy: .public), selection of \(self.selection?.length ?? -1, privacy: .public) characters, read-only \(self.isReadOnly, privacy: .public)"
        )
    }

    var isTargetFrontmost: Bool {
        guard let app else { return true }
        return NSWorkspace.shared.frontmostApplication?.processIdentifier == app
    }

    func restoreSelection() {
        guard let element, let selection, selection.length > 0 else { return }
        let current = Self.selectedRange(of: element)
        guard current?.location != selection.location || current?.length != selection.length else { return }
        let restored = Self.select(selection, in: element)
        Log.insertion.info("Selection restored before inserting: \(restored, privacy: .public)")
    }

    func moveToEndOfSelection() async {
        if let element, let selection {
            let end = CFRange(location: selection.location + selection.length, length: 0)
            if Self.select(end, in: element), Self.selectedRange(of: element)?.length == 0 {
                return
            }
        }
        // Where the selection cannot be set, the right arrow moves behind it.
        _ = CommandKeystroke.post(key: CGKeyCode(kVK_RightArrow))
        try? await Task.sleep(for: Self.keystrokeDelay)
    }

    func isStillSelected(_ text: String) -> Bool {
        guard case .text(let current) = SelectionReader.selectedText() else { return false }
        let trimmed = current.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.hasPrefix(text)
    }

    var isMultiline: Bool {
        role == (kAXTextAreaRole as String) || role == "AXWebArea"
    }

    var fieldFrame: CGRect? {
        guard let element,
            let positionValue = Self.copyAttribute(kAXPositionAttribute, of: element),
            let sizeValue = Self.copyAttribute(kAXSizeAttribute, of: element),
            CFGetTypeID(positionValue) == AXValueGetTypeID(), CFGetTypeID(sizeValue) == AXValueGetTypeID()
        else { return nil }
        var position = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(unsafeDowncast(positionValue, to: AXValue.self), .cgPoint, &position),
            AXValueGetValue(unsafeDowncast(sizeValue, to: AXValue.self), .cgSize, &size)
        else { return nil }
        // Accessibility counts from the top left of the main display.
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: position.x, y: mainHeight - position.y - size.height, width: size.width, height: size.height)
    }

    func undo() -> Bool {
        if let own = OwnTextView.focused {
            own.undoManager?.undo()
            return true
        }
        return CommandKeystroke.post("z")
    }

    func redo() -> Bool {
        if let own = OwnTextView.focused {
            own.undoManager?.redo()
            return true
        }
        return CommandKeystroke.post("z", shift: true)
    }

    func deleteBackward(_ count: Int) async -> Bool {
        for index in 0..<count {
            guard CommandKeystroke.post(key: CGKeyCode(kVK_Delete)) else { return false }
            if index % Self.deleteGroup == Self.deleteGroup - 1 {
                try? await Task.sleep(for: Self.deleteGroupDelay)
            }
        }
        return true
    }

    func endsBeforeCursor(with text: String) -> Bool {
        guard case .after(let before) = FocusedTextReader.cursorContext() else { return false }
        return Self.ends(before, with: text)
    }

    /// Whether `before` ends with the last characters of `text`. An end of only a few
    /// characters says nothing: "ok." may have been there already.
    static func ends(_ before: String, with text: String) -> Bool {
        let end = text.trimmingCharacters(in: .whitespacesAndNewlines).suffix(comparedEnd)
        return end.count >= shortestComparedEnd && before.hasSuffix(end)
    }

    func hasMovedOn(from text: String) -> Bool {
        // A terminal says that the cursor is at the start, so that says nothing.
        guard case .after(let before) = FocusedTextReader.cursorContext() else { return false }
        return !Self.stillEnds(before, with: text)
    }

    /// Whether `before` ends as `text` does, apart from what inserting may have changed:
    /// white space and a capital letter.
    static func stillEnds(_ before: String, with text: String) -> Bool {
        let before = before.filter { !$0.isWhitespace }.lowercased()
        return before.hasSuffix(text.filter { !$0.isWhitespace }.lowercased().suffix(comparedEnd))
    }

    private static func focusedElement() -> AXUIElement? {
        let systemWide = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(systemWide, timeout)
        guard let focused = copyAttribute(kAXFocusedUIElementAttribute, of: systemWide),
            CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }
        return unsafeDowncast(focused, to: AXUIElement.self)
    }

    private static func selectedRange(of element: AXUIElement) -> CFRange? {
        guard let value = copyAttribute(kAXSelectedTextRangeAttribute, of: element),
            CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        var range = CFRange()
        guard AXValueGetValue(unsafeDowncast(value, to: AXValue.self), .cfRange, &range) else { return nil }
        return range
    }

    private static func select(_ range: CFRange, in element: AXUIElement) -> Bool {
        var range = range
        guard let value = AXValueCreate(.cfRange, &range) else { return false }
        return AXUIElementSetAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, value) == .success
    }

    private static func copyAttribute(_ name: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }
}
