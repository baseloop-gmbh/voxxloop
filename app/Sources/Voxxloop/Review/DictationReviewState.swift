/// What the review of a dictation shows.
enum DictationReviewState: Equatable, Sendable {
    case idle
    /// The dictation is in the app without cleanup, and can be corrected.
    case inserted
    /// The cleaned-up text is in the app.
    case cleaned
    /// One version is being taken out of the app and the other put in.
    case exchanging(for: DictationVersion)
    /// What was said is in the app, as the speech model heard it.
    case spoken
    /// The user says what should be different.
    case listening
    /// Claude applies the correction. The text in the app is as it was.
    case correcting
    /// The corrected text is in the app.
    case corrected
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

extension DictationReviewState {
    /// What is shown while a version is in the app.
    init(_ version: DictationVersion) {
        switch version {
        case .spoken: self = .spoken
        case .cleaned: self = .cleaned
        case .corrected: self = .corrected
        }
    }

    /// Whether a text of the dictation is in the app and nothing is under way, so that it
    /// can be exchanged or corrected.
    var isResting: Bool {
        switch self {
        case .inserted, .cleaned, .spoken, .corrected, .unchanged: true
        case .idle, .exchanging, .listening, .correcting, .shown, .notice, .failed: false
        }
    }
}
