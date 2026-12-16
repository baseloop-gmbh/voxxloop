/// The versions of a dictation that can be in the app.
enum DictationVersion: Equatable, Sendable {
    /// What was said, as the speech model heard it.
    case spoken
    /// What cleanup made of it.
    case cleaned
    /// What Claude made of it after a spoken correction.
    case corrected
}
