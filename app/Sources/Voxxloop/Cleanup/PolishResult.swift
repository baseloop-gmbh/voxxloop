/// What Claude made of a dictation.
struct PolishResult: Equatable, Sendable {
    enum Kind: Equatable, Sendable {
        /// The transcript, cleaned up.
        case cleaned
        /// A new version of the selected text, meant to take its place (rewritten,
        /// shortened, translated).
        case replacement
        /// New text about the selected text, such as a reply or a summary. It must not
        /// overwrite the selection it answers.
        case newText
    }

    var text: String
    var kind: Kind = .cleaned
    /// The model that wrote the text, as the history names it: Claude's model ID, or the
    /// name of the model on this Mac.
    var model: String?
}
