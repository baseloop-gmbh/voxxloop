/// The user's terms (SPEC section 4, Vocabulary).
struct Vocabulary: Codable, Equatable, Sendable {
    /// Passed to the speech model as a prompt and to Claude as "spell these exactly".
    var hints: [String]
    var replacements: [Replacement]

    /// What a new user starts with: one example of each list, to be replaced with their
    /// own terms (SPEC section 4).
    static let starter = Vocabulary(
        hints: ["Claude Code", "GitHub"],
        replacements: [Replacement(spoken: "voks loop", written: "voxxloop")]
    )

    /// Hints without blanks and duplicates, in their order.
    var cleanHints: [String] {
        var seen = Set<String>()
        return hints.map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }
}
