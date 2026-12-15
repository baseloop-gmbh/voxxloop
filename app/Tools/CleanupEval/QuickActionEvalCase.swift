import Foundation

@testable import Voxxloop

/// One made-up text for a quick action with the model on this Mac, and what the result
/// has to keep (`quick-action-cases.json`).
struct QuickActionEvalCase: Decodable, Sendable {
    var id: String
    /// The id of a shipped action.
    var action: String
    /// The language folder the action is read from; English when left out.
    var language: String?
    /// For a translation.
    var source: String?
    var target: String?
    /// Whether the model voxxloop ships has to pass it. The others show what it does
    /// less well and are only reported.
    var required: Bool
    var text: String
    var mustContain: [String]?
    var mustNotContain: [String]?
    /// Asked for and reported, but not a failure: a translation that leaves a sentence out.
    var shouldContain: [String]?
    /// The length of the result, as a share of the length of the text.
    var minRatio: Double?
    var maxRatio: Double?
    /// How alike the result and the text have to be, by words; for a text with nothing to change.
    var minSimilarity: Double?

    /// Every case in the file next to this one.
    static func all() throws -> [QuickActionEvalCase] {
        struct File: Decodable {
            var cases: [QuickActionEvalCase]
        }
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "quick-action-cases.json")
        return try JSONDecoder().decode(File.self, from: Data(contentsOf: url)).cases
    }

    /// The request the app would make: the shipped action from the repository, not from
    /// the user's own list.
    func request() throws -> RewriteRequest {
        let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../../actions")
        let library = ActionLibrary(directory: folder.standardizedFileURL, language: language ?? "en")
        guard let action = library.action(id: action) else { throw CocoaError(.fileNoSuchFile) }
        let direction = target.map {
            TranslationDirection(source: source, target: $0, languages: [source, $0].compactMap(\.self))
        }
        return RewriteRequest(action: action, text: text, direction: direction)
    }

    /// What the result lacks. Empty when the case passes.
    func failures(of output: String) -> [String] {
        var failures: [String] = []
        for part in mustContain ?? [] where output.range(of: part, options: .caseInsensitive) == nil {
            failures.append("missing '\(part)'")
        }
        for part in mustNotContain ?? [] where output.range(of: part, options: .caseInsensitive) != nil {
            failures.append("has '\(part)'")
        }
        let ratio = Double(output.count) / Double(max(text.count, 1))
        if let minRatio, ratio < minRatio { failures.append(String(format: "too short (%.2f)", ratio)) }
        if let maxRatio, ratio > maxRatio { failures.append(String(format: "too long (%.2f)", ratio)) }
        if let minSimilarity {
            let similarity = CleanupEvalScore.similarity(output, text)
            if similarity < minSimilarity { failures.append(String(format: "changed (%.2f)", similarity)) }
        }
        return failures
    }

    /// What a good result would also have.
    func weaknesses(of output: String) -> [String] {
        (shouldContain ?? []).filter { output.range(of: $0, options: .caseInsensitive) == nil }
            .map { "without '\($0)'" }
    }
}
