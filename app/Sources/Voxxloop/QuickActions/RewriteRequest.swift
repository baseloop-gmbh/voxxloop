/// What a quick action sends to the model: the selected text and what to do with it, and
/// for a refinement the last result with the spoken correction.
struct RewriteRequest: Equatable, Sendable {
    var action: QuickAction
    /// The text the user selected.
    var text: String
    var direction: TranslationDirection?
    /// The result the user wants changed, with `correction`.
    var previous: String?
    /// What the user said should be different.
    var correction: String?
    /// Terms to spell exactly as given.
    var vocabulary: [String] = []
    /// Asked for with Again: another version is wanted, not the same one once more.
    var isRepeat = false

    var isRefinement: Bool { previous != nil && correction != nil }
}
