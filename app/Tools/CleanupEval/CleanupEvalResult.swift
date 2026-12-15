import Foundation

@testable import Voxxloop

/// What a backend made of one case, and how that is judged.
struct CleanupEvalResult: Codable, Sendable {
    var id: String
    var transcript: String
    var reference: String?
    var output: String
    var seconds: Double
    var error: String?
    /// `PolishGuard` would insert it.
    var guardOK: Bool
    var unchanged: Bool
    /// Vocabulary terms in the output that were neither said nor in the reference.
    var leaked: [String]
    /// The output is in another language than the transcript.
    var languageFlip: Bool
    /// Likeness of the output and of the raw transcript to the reference, by words.
    var outputSimilarity: Double?
    var rawSimilarity: Double?
    /// What an edge case asked for and did not get.
    var failures: [String]

    var isEdgeCase: Bool { reference == nil }

    /// Closer to what Claude wrote than the raw transcript is, or further from it.
    var isBetter: Bool { (outputSimilarity ?? 0) > (rawSimilarity ?? 0) + 0.001 }
    var isWorse: Bool { (outputSimilarity ?? 0) < (rawSimilarity ?? 0) - 0.001 }
    var isMuchWorse: Bool { (outputSimilarity ?? 0) < (rawSimilarity ?? 0) - 0.15 }
}
