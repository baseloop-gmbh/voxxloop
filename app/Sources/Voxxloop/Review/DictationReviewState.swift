/// What the review of a cleaned-up dictation shows.
enum DictationReviewState: Equatable, Sendable {
    case idle
    /// The cleaned-up text is in the app.
    case cleaned
    /// One version is being taken out of the app and the other put in.
    case exchanging(for: DictationVersion)
    /// What was said is in the app, as the speech model heard it.
    case spoken
    /// The changes of the last dictation are open again, from the menu. Nothing can be
    /// taken back any more: what the app would undo now may be something else.
    case shown
    /// Cleanup ran on the dictation and found nothing to change.
    case unchanged
    /// A short sentence that is not a failure, such as where the text is now.
    case notice(String)
    /// A short, user-facing sentence.
    case failed(String)
}
