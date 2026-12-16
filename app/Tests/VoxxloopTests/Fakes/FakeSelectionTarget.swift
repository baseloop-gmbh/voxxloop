import CoreGraphics

@testable import Voxxloop

@MainActor
final class FakeSelectionTarget: SelectionTarget {
    var isTargetFrontmost = true
    /// As if the selection were on a web page.
    var isReadOnly = false
    /// As if a paste did not replace the selection: the text is read-only.
    var stillSelected = false
    var isMultiline = false
    var fieldFrame: CGRect?
    var canUndo = true
    /// As if the app had no undo for a paste: the text is still before the cursor.
    var keepsTextAfterUndo = false
    /// As if the user had gone on writing.
    var movedOn = false
    private(set) var deleted: [Int] = []
    /// What happened, in order: "remember", "restore", "end", "undo", "redo".
    private(set) var calls: [String] = []

    func remember() { calls.append("remember") }
    func restoreSelection() { calls.append("restore") }
    func moveToEndOfSelection() async { calls.append("end") }
    func isStillSelected(_ text: String) -> Bool { stillSelected }

    func undo() -> Bool {
        calls.append("undo")
        return canUndo
    }

    func redo() -> Bool {
        calls.append("redo")
        return canUndo
    }

    func deleteBackward(_ count: Int) async -> Bool {
        calls.append("delete")
        deleted.append(count)
        return canUndo
    }

    func endsBeforeCursor(with text: String) -> Bool { keepsTextAfterUndo }

    func hasMovedOn(from text: String) -> Bool { movedOn }
}
