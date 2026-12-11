/// How dictated text gets into the target app.
enum InsertionMethod: String, Codable, CaseIterable, Equatable, Sendable {
    /// Pasteboard and Cmd+V. Fast for any length.
    case paste
    /// Synthetic key events, as if typed. Terminals show the text in full instead of
    /// collapsing it into a "pasted text" placeholder.
    case type
}
