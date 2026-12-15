import Foundation
import Testing

@testable import Voxxloop

/// Runs the cleanup on this Mac over the history on this Mac and the made-up edge cases,
/// the way the app runs it: vocabulary correction, `SmallModelCleanupPrompt`, the model,
/// `PolishGuard`. Runs only with `make eval-cleanup`, which sets CLEANUP_EVAL. Writes
/// the outputs to build/cleanup-eval, which is not part of the repository: the history
/// is the user's own text.
@MainActor
struct CleanupEvalTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private nonisolated static let isEnabled = environment["CLEANUP_EVAL"] != nil

    @Test(.enabled(if: isEnabled), .timeLimit(.minutes(30)))
    func cleanupOnThisMac() async throws {
        // Make passes the variables on empty when they are not set.
        let environment = Self.environment.filter { !$0.value.isEmpty }
        let backend: CleanupBackend = environment["CLEANUP_EVAL_BACKEND"] == "apple" ? .appleOnDevice : .localMLX
        let directory = environment["CLEANUP_EVAL_MODEL"].map { URL(filePath: $0) } ?? CleanupModel.storageDirectory
        let output = URL(filePath: try #require(environment["CLEANUP_EVAL_OUT"], "CLEANUP_EVAL_OUT is not set"))
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let suite = "CleanupEvalTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let settings = CleanupSettings(defaults: defaults)
        settings.backend = backend
        settings.isLocalOnly = true
        let claude = ClaudePolisher(keyStore: FakeAPIKeyStore(), settings: settings)
        let router = PolisherRouter(
            settings: settings,
            backends: [.localMLX: MLXPolisher(modelDirectory: directory), .appleOnDevice: AppleOnDevicePolisher()],
            rewriters: [.claude: claude])

        let cases =
            CleanupEvalData.historyCases(limit: environment["CLEANUP_EVAL_LIMIT"].flatMap(Int.init))
            + (try CleanupEvalData.edgeCases())
        try #require(
            router.availability(in: .standard, writing: false) == .ready, "The backend is not ready on this Mac.")
        await router.prepare(for: .standard)

        var results: [CleanupEvalResult] = []
        for item in cases {
            var mode = item.mode
            mode.polish = true
            mode.cleanupBackend = nil
            let request = PolishRequest(transcript: item.transcript, mode: mode, vocabulary: item.vocabulary)
            let start = ContinuousClock.now
            var text = ""
            var failure: String?
            do {
                text = try await router.polish(request).text
            } catch {
                // As in the app: when cleanup fails, what was said is inserted.
                failure = String(describing: error)
                text = item.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            let seconds = Double((ContinuousClock.now - start) / .milliseconds(1)) / 1_000
            results.append(CleanupEvalScore.result(for: item, output: text, seconds: seconds, error: failure))
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let lines = try results.map { String(decoding: try encoder.encode($0), as: UTF8.self) }
        let name = backend == .localMLX ? "qwen" : "apple"
        try lines.joined(separator: "\n").write(
            to: output.appending(path: "results-\(name).jsonl"), atomically: true, encoding: .utf8)
        let summary = CleanupEvalSummary(results: results)
        var text = summary.text
        if backend == .localMLX {
            let memory = MLXPolisher.memory
            text += String(
                format: "\nmemory: %.2f GB with the model loaded, %.2f GB at most",
                Double(memory.active) / 1e9, Double(memory.peak) / 1e9)
        }
        try (text + "\n").write(
            to: output.appending(path: "summary-\(name).txt"), atomically: true, encoding: .utf8)
        // The summary holds numbers and the ids of made-up cases, no dictated text.
        print(text)

        // The bar for the model voxxloop ships (issue #7); Apple's model is the basic one.
        if backend == .localMLX {
            #expect(summary.errors == 0)
            #expect(summary.edgePassed == results.filter(\.isEdgeCase).count, "\(summary.edgeFailures)")
            #expect(summary.leaks == 0)
            #expect(summary.languageFlips == 0)
            #expect(summary.better > summary.worse)
        }
    }

    /// A cleanup that meets a model still loading ends with its time limit, not with the
    /// load, and the load goes on for the next dictation.
    @Test(.enabled(if: isEnabled && environment["CLEANUP_EVAL_BACKEND"] != "apple"))
    func theTimeLimitHoldsWhileTheModelLoads() async throws {
        let environment = Self.environment.filter { !$0.value.isEmpty }
        let directory = environment["CLEANUP_EVAL_MODEL"].map { URL(filePath: $0) } ?? CleanupModel.storageDirectory
        let polisher = MLXPolisher(modelDirectory: directory)
        let request = PolishRequest(transcript: "um hello world how are you today", mode: .standard)

        let start = ContinuousClock.now
        await #expect(throws: Deadline.Exceeded.self) {
            try await Deadline.run(within: .milliseconds(10)) { try await polisher.polish(request) }
        }
        #expect(ContinuousClock.now - start < .milliseconds(250))
        #expect(try await polisher.polish(request).text.isEmpty == false)
    }

    /// Writes the prompt of every case with the tokens the app makes of it, for
    /// `check-tokens.py`: the app writes the model's chat prompt itself and uses the
    /// speech engine's tokenizer, and both have to give what the model's own template
    /// and tokenizer give.
    @Test(.enabled(if: isEnabled && environment["CLEANUP_EVAL_BACKEND"] != "apple"))
    func writesPromptTokens() async throws {
        let environment = Self.environment.filter { !$0.value.isEmpty }
        let directory = environment["CLEANUP_EVAL_MODEL"].map { URL(filePath: $0) } ?? CleanupModel.storageDirectory
        let output = URL(filePath: try #require(environment["CLEANUP_EVAL_OUT"], "CLEANUP_EVAL_OUT is not set"))
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let tokenizer = try await CleanupTokenizerLoader().load(from: directory)

        struct Line: Encodable {
            var id: String
            var system: String
            var user: String
            var tokens: [Int]
        }
        let encoder = JSONEncoder()
        var lines = [
            String(decoding: try encoder.encode(["model": directory.path(percentEncoded: false)]), as: UTF8.self)
        ]
        let cases = CleanupEvalData.historyCases(limit: nil) + (try CleanupEvalData.edgeCases())
        for item in cases {
            let request = PolishRequest(transcript: item.transcript, mode: item.mode, vocabulary: item.vocabulary)
            let system = SmallModelCleanupPrompt.system(for: request)
            let user = SmallModelCleanupPrompt.user(transcript: item.transcript)
            let tokens = tokenizer.encode(
                text: QwenChatPrompt.render(system: system, user: user), addSpecialTokens: false)
            #expect(!tokens.isEmpty)
            lines.append(
                String(
                    decoding: try encoder.encode(Line(id: item.id, system: system, user: user, tokens: tokens)),
                    as: UTF8.self))
        }
        try lines.joined(separator: "\n").write(
            to: output.appending(path: "prompts-qwen.jsonl"), atomically: true, encoding: .utf8)
    }
}
