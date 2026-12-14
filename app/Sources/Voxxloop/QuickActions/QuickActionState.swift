/// The states of one quick action, from the key to the overlay closing.
enum QuickActionState: Equatable, Sendable {
    case idle
    /// The list of the quick action key is open and nothing runs yet.
    case choosing
    /// Claude is working on the selected text.
    case running
    /// The result is shown and nothing in the app has changed yet.
    case preview
    /// The result is shown and a spoken correction is being recorded.
    case listening
    case inserting
    /// The result is in the app or on the clipboard; the overlay offers what comes next.
    case done(QuickActionOutcome)
    /// The change was taken back and the original text is in the app again.
    case undone
    /// A short sentence that is not a failure, such as "Select some text first."
    case notice(String)
    /// A short, user-facing sentence.
    case failed(String)
}
