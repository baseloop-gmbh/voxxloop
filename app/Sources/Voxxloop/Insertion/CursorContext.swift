/// What is directly before the insertion point of the focused text field.
enum CursorContext: Equatable, Sendable {
    /// The app does not say (terminals, some Electron apps).
    case unknown
    /// The field is empty or the cursor is at its very beginning.
    case atStart
    /// Up to `FocusedTextReader.contextLength` characters directly before the cursor,
    /// never empty.
    case after(String)
}
