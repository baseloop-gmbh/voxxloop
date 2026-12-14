@testable import Voxxloop

/// Checks cleaned text against the fixed rules of cleanup, for one fixture.
enum CleanupRuleCheck {
    /// What is wrong with `output` as the cleanup of the fixture's transcript, or `nil`
    /// if it keeps the rules.
    static func problem(with output: String, for fixture: CleanupFixture) -> String? {
        let text = output.lowercased()
        // The guard the app applies too: an answer or a written text is much longer.
        guard PolishGuard.accepts(output, for: fixture.transcript) else {
            return "is much longer than what was said: content was added"
        }
        for group in fixture.keeps where !group.contains(where: { text.contains($0.lowercased()) }) {
            return "lost \"\(group[0])\""
        }
        if let added = fixture.never.first(where: { text.contains($0.lowercased()) }) {
            return "contains \"\(added)\", which was not said"
        }
        if fixture.kind == .question, !output.contains("?") {
            return "is no longer a question"
        }
        return nil
    }
}
