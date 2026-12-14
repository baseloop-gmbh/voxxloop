import CoreGraphics

/// Where the selected text of a quick action is: remembers the selection when the action
/// starts, puts it back before the result is inserted and undoes the change.
@MainActor
protocol SelectionTarget {
    /// Remembers the frontmost app, its focused element and the selection in it. Called
    /// when a selection was read.
    func remember()
    /// Whether the remembered selection is in text that cannot be edited, such as a web
    /// page: a result goes to the clipboard there.
    var isReadOnly: Bool { get }
    /// Whether the app remembered is still the frontmost one, so that a paste reaches it.
    var isTargetFrontmost: Bool { get }
    /// Selects again what was selected at `remember()`, if the app dropped the selection
    /// meanwhile, for example on a click.
    func restoreSelection()
    /// Puts the cursor behind the remembered selection, for a result that goes after it.
    func moveToEndOfSelection() async
    /// Whether the app says that `text` is still selected: a paste did not replace it,
    /// so the text cannot be edited. `false` when the app does not tell.
    func isStillSelected(_ text: String) -> Bool
    /// Whether the remembered element holds text in several lines.
    var isMultiline: Bool { get }
    /// The frame of the remembered element on screen, origin bottom left, if the app
    /// reports one.
    var fieldFrame: CGRect? { get }
    /// Takes back the last change in the app. Returns `false` if that could not be asked.
    func undo() -> Bool
    func redo() -> Bool
}
