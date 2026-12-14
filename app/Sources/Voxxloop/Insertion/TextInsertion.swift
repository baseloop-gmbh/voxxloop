/// How a text reached the frontmost app, which decides how it can be taken back.
enum TextInsertion: Equatable, Sendable {
    /// Pasted with ⌘V: the app's own undo takes it back.
    case pasted
    /// Typed as key events, this many characters: deleting them takes it back.
    case typed(characters: Int)
    /// Pasted where text is typed otherwise, because it was too long to type. A terminal
    /// has no undo for it.
    case pastedInsteadOfTyped
}
