import Foundation

@testable import Voxxloop

/// Where the cases of the evaluation come from.
enum CleanupEvalData {
    private static let support = URL.applicationSupportDirectory.appending(path: "voxxloop")

    /// The dictations in the history on this Mac that have a transcript and were not
    /// cleaned up on this Mac, oldest first, with the user's modes and vocabulary. Read
    /// only, and never part of the repository; empty on a Mac without history.
    static func historyCases(limit: Int?) -> [CleanupEvalCase] {
        struct Entry: Decodable {
            var text: String
            var transcript: String?
            var modeID: String?
            var cleanupModel: String?
        }
        let modes = read([Mode].self, "modes.json") ?? Mode.builtIn
        let vocabulary = read(Vocabulary.self, "vocabulary.json")?.cleanHints ?? []
        let lines = (try? String(contentsOf: support.appending(path: "history.jsonl"), encoding: .utf8)) ?? ""
        let entries = lines.split(separator: "\n")
            .compactMap { try? JSONDecoder().decode(Entry.self, from: Data($0.utf8)) }
            .filter { $0.transcript != nil && isReference(cleanedUpBy: $0.cleanupModel) }
        return entries.prefix(limit ?? entries.count).enumerated().map { index, entry in
            CleanupEvalCase(
                id: "h\(index)", transcript: entry.transcript ?? "", reference: entry.text,
                mode: mode(entry.modeID, in: modes), vocabulary: vocabulary)
        }
    }

    /// Whether a text from this model can be what a model on this Mac is measured
    /// against. Its own earlier output cannot: nearly every case would count as better.
    /// An entry kept before the model was recorded names none and counts as Claude's.
    static func isReference(cleanedUpBy model: String?) -> Bool {
        guard let model else { return true }
        return model != CleanupModel.qwen?.name && model != AppleIntelligence.modelName
    }

    /// The made-up cases next to this file, with the modes that ship with the app and a
    /// vocabulary of their own, so that they give the same result on every Mac.
    static func edgeCases() throws -> [CleanupEvalCase] {
        struct File: Decodable {
            struct Case: Decodable {
                var id: String
                var mode: String
                var transcript: String
                var `repeat`: Int?
                var mustContain: [String]?
                var mustNotContain: [String]?
                var question: Bool?
            }
            var vocabulary: [String]
            var cases: [Case]
        }
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "edge-cases.json")
        let file = try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        return file.cases.map { item in
            CleanupEvalCase(
                id: item.id,
                transcript: Array(repeating: item.transcript, count: item.repeat ?? 1).joined(separator: " "),
                mode: mode(item.mode, in: Mode.builtIn), vocabulary: file.vocabulary,
                mustContain: item.mustContain ?? [], mustNotContain: item.mustNotContain ?? [],
                question: item.question ?? false)
        }
    }

    private static func mode(_ id: String?, in modes: [Mode]) -> Mode {
        modes.first { $0.id == id } ?? modes.first(where: \.isDefault) ?? .standard
    }

    private static func read<T: Decodable>(_ type: T.Type, _ file: String) -> T? {
        guard let data = try? Data(contentsOf: support.appending(path: file)) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }
}
