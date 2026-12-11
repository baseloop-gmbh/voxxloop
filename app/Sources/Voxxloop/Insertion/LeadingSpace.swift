/// Decides whether dictated text needs a space in front, so it does not stick to the
/// word before the cursor.
enum LeadingSpace {
    /// Characters after which no space is wanted, besides whitespace.
    private static let openers: Set<Character> = ["(", "[", "{", "\"", "'", "„", "“", "‘", "«", "/", "-"]
    /// Text starting with one of these attaches to what is before it.
    private static let closers: Set<Character> = [".", ",", ";", ":", "!", "?", ")", "]", "}"]

    /// - Parameter whenUnknown: Whether to add a space if the app does not report what
    ///   is before the cursor.
    static func isNeeded(before text: String, context: CursorContext, whenUnknown: Bool) -> Bool {
        guard let first = text.first, !first.isWhitespace, !closers.contains(first) else { return false }
        switch context {
        case .atStart:
            return false
        case .after(let before):
            guard let character = before.last else { return false }
            return !character.isWhitespace && !openers.contains(character)
        case .unknown:
            return whenUnknown
        }
    }
}
