import Foundation

/// Catches a model that answered a dictated question instead of cleaning it up: such
/// output is much longer than the input (SPEC section 5). For a model on this Mac it
/// also catches output that is not what was said at all.
enum PolishGuard {
    static let maxGrowth = 1.5
    /// Short inputs may grow by a few characters of punctuation.
    static let slack = 20
    /// Room for a greeting and a sign-off from the user's personal style.
    static let styleAllowance = 150

    static func accepts(_ output: String, for input: String, hasStyle: Bool = false) -> Bool {
        guard !output.isEmpty else { return false }
        let extra = hasStyle ? styleAllowance : 0
        let limit = max(Int(Double(input.count) * maxGrowth), input.count + slack) + extra
        return output.count <= limit
    }

    /// The share of the output's words that have to be words that were said.
    static let minimumKeptWords = 0.5
    /// A longer word also counts when it is in what was said without the spaces, as
    /// "SharePoint" is in "share point".
    private static let minimumJoinedLength = 5

    /// Whether `output` is `input` cleaned up and not another text: a small model now
    /// and then translates a dictation, or writes that it cannot do this. Cleanup takes
    /// words out and changes how they are written; it does not bring many new ones.
    static func keepsWording(_ output: String, of input: String) -> Bool {
        let written = words(output)
        guard !written.isEmpty else { return false }
        let said = words(input)
        let known = Set(said)
        let joined = said.joined()
        let kept = written.count { word in
            known.contains(word) || (word.count >= minimumJoinedLength && joined.contains(word))
        }
        return Double(kept) >= Double(written.count) * minimumKeptWords
    }

    private static func words(_ text: String) -> [String] {
        text.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
    }
}
