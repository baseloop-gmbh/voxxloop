/// A named profile for how dictated text is handled. Only the built-in modes exist so
/// far; M4 makes them editable.
struct Mode: Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let bundleIDs: Set<String>
    let insertion: InsertionMethod
    /// Whether Claude cleans up the transcript.
    let polish: Bool
    /// How to clean up, added to the fixed rules.
    let instructions: String

    /// Terminals and coding agents in them: text is typed, so it can be read before
    /// pressing Enter.
    static let terminal = Mode(
        id: "terminal",
        name: String(localized: "Terminal"),
        bundleIDs: [
            "com.mitchellh.ghostty",
            "com.superlogical.rex",
            "com.apple.Terminal",
            "com.googlecode.iterm2",
        ],
        insertion: .type,
        // Fast and local: the speech model's punctuation is enough at a prompt.
        polish: false,
        instructions: ""
    )

    /// Everything else.
    static let standard = Mode(
        id: "default",
        name: String(localized: "Default"),
        bundleIDs: [],
        insertion: .paste,
        polish: true,
        instructions: """
            Remove filler words (such as um, uh, äh, ähm), false starts, stutters and accidental \
            repetitions. Fix punctuation, capitalisation and obvious recognition errors. Keep the \
            wording, tone and meaning; do not rephrase, summarise or shorten beyond that.
            """
    )

    static let builtIn: [Mode] = [.terminal]
}
