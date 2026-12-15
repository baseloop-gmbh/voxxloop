/// One selected text and everything done with it until the overlay closes.
struct QuickActionSession: Equatable, Sendable {
    /// The action that runs next or ran last.
    var action: QuickAction
    var direction: TranslationDirection?
    /// The selected text, without the whitespace around it.
    let original: String
    /// Whitespace the selection began and ended with. It stays where it was.
    var leading = ""
    var trailing = ""
    /// Where the text of this session is processed, as it was when the action started.
    var backend: CleanupBackend = .claude
    var versions: [QuickActionVersion] = []
    /// The index of the version the overlay shows.
    var shown = 0
    /// The index of the version that is in the app, once one was applied.
    var applied: Int?
    var outcome: QuickActionOutcome?
    /// A sentence about the last attempt, shown while the preview stays open.
    var message: String?

    var current: QuickActionVersion? {
        versions.indices.contains(shown) ? versions[shown] : nil
    }

    /// The version that is in the app.
    var appliedVersion: QuickActionVersion? {
        applied.flatMap { versions.indices.contains($0) ? versions[$0] : nil }
    }
}
