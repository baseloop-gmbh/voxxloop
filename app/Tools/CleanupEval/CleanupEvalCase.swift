import Foundation

@testable import Voxxloop

/// One dictation of the evaluation: from the history on this Mac, with what Claude made
/// of it as the reference, or a made-up edge case with checks of its own.
struct CleanupEvalCase: Sendable {
    var id: String
    var transcript: String
    /// What was inserted after cleanup with Claude; `nil` for an edge case.
    var reference: String?
    var mode: Mode
    var vocabulary: [String]
    var mustContain: [String] = []
    var mustNotContain: [String] = []
    /// The output has to stay a question.
    var question = false

    var isEdgeCase: Bool { reference == nil }
}
