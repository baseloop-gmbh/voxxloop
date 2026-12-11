/// The user's terms (SPEC section 4, Vocabulary).
struct Vocabulary: Codable, Equatable, Sendable {
    /// Passed to the speech model as a prompt and to Claude as "spell these exactly".
    var hints: [String]
    var replacements: [Replacement]

    /// The author's own terms, used for testing the first version (SPEC section 4).
    static let seed = Vocabulary(
        hints: [
            "SharePoint", "SPFx", "PnP", "PnP PowerShell", "Microsoft 365", "M365", "Teams", "Entra ID",
            "Azure", "Langdock", "Claude Code", "baseloop", "beatloop", "hololoop", "immotap", "365BOX",
            "Hanso", "mise", "pnpm", "worktree", "repo", "README", ".env",
        ],
        replacements: []
    )

    /// Hints without blanks and duplicates, in their order.
    var cleanHints: [String] {
        var seen = Set<String>()
        return hints.map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }
}
