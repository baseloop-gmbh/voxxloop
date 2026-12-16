import AppKit
import Testing

@testable import Voxxloop

@MainActor
struct OwnTextViewTests {
    private func makeView(_ text: String) -> (NSWindow, NSTextView) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 100), styleMask: [.titled], backing: .buffered,
            defer: true)
        window.isReleasedWhenClosed = false
        let view = NSTextView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        view.allowsUndo = true
        view.string = text
        window.contentView = view
        return (window, view)
    }

    @Test func replacesTheSelectionAndCanBeUndone() {
        let (window, view) = makeView("Hello world")
        defer { window.close() }
        view.setSelectedRange(NSRange(location: 6, length: 5))

        #expect(OwnTextView.insert("there", into: view))
        #expect(view.string == "Hello there")

        view.undoManager?.undo()
        #expect(view.string == "Hello world")
    }

    @Test func leavesAFieldThatTakesNoTextAlone() {
        let (window, view) = makeView("Hello")
        defer { window.close() }
        view.isEditable = false

        #expect(!OwnTextView.insert("there", into: view))
        #expect(view.string == "Hello")
    }
}
