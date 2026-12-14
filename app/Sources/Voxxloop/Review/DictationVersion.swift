/// The two texts of a cleaned-up dictation.
enum DictationVersion: Equatable, Sendable {
    /// What was said, as the speech model heard it.
    case spoken
    /// What cleanup made of it.
    case cleaned
}
