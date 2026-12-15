import Foundation
import Testing

@testable import Voxxloop

/// Runs the shipped quick actions with the model on this Mac over made-up texts, the way
/// the app runs them: through the router with "local only" on, with the prompt Claude
/// gets. Runs only with `make eval-cleanup`. The texts are part of the repository, so
/// the result is the same on every Mac.
@MainActor
struct QuickActionEvalTests {
    private nonisolated static let environment = ProcessInfo.processInfo.environment
    private nonisolated static let isEnabled =
        environment["CLEANUP_EVAL"] != nil && environment["CLEANUP_EVAL_BACKEND"] != "apple"

    @Test(.enabled(if: isEnabled), .timeLimit(.minutes(15)))
    func quickActionsOnThisMac() async throws {
        // Make passes the variables on empty when they are not set.
        let environment = Self.environment.filter { !$0.value.isEmpty }
        let directory = environment["CLEANUP_EVAL_MODEL"].map { URL(filePath: $0) } ?? CleanupModel.storageDirectory
        let output = URL(filePath: try #require(environment["CLEANUP_EVAL_OUT"], "CLEANUP_EVAL_OUT is not set"))
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

        let suite = "QuickActionEvalTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let settings = CleanupSettings(defaults: defaults)
        settings.backend = .localMLX
        settings.isLocalOnly = true
        let local = MLXPolisher(modelDirectory: directory)
        let router = PolisherRouter(
            settings: settings, backends: [.localMLX: local], rewriters: [.localMLX: local])
        try #require(router.availability == .ready, "The model is not ready on this Mac.")
        await router.prepare(for: .standard)

        var results: [QuickActionEvalResult] = []
        for item in try QuickActionEvalCase.all() {
            let request = try item.request()
            let start = ContinuousClock.now
            var text = ""
            var failure: String?
            do {
                text = try await router.rewrite(request)
            } catch {
                failure = String(describing: error)
            }
            let seconds = Double((ContinuousClock.now - start) / .milliseconds(1)) / 1_000
            results.append(
                QuickActionEvalResult(
                    id: item.id, required: item.required, text: item.text, output: text, seconds: seconds,
                    error: failure, failures: failure == nil ? item.failures(of: text) : [],
                    weaknesses: item.weaknesses(of: text)))
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let lines = try results.map { String(decoding: try encoder.encode($0), as: UTF8.self) }
        try lines.joined(separator: "\n").write(
            to: output.appending(path: "quick-actions-qwen.jsonl"), atomically: true, encoding: .utf8)
        let summary = QuickActionEvalResult.summary(of: results)
        try (summary + "\n").write(
            to: output.appending(path: "summary-quick-actions.txt"), atomically: true, encoding: .utf8)
        print(summary)

        // The bar: what voxxloop says the model does well has to hold.
        let failed = results.filter { $0.required && !$0.passed }.map(\.id)
        #expect(failed.isEmpty, "\(failed)")
    }

    /// The prompts of the cases with the tokens the app makes of them, for
    /// `check-tokens.py`, as `CleanupEvalTests.writesPromptTokens` does for cleanup. A
    /// quick action's prompt has tags and line breaks a dictation never has.
    @Test(.enabled(if: isEnabled))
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
        for item in try QuickActionEvalCase.all() {
            let request = try item.request()
            let system = QuickActionPrompt.system(for: request)
            let user = QuickActionPrompt.user(for: request)
            let tokens = tokenizer.encode(
                text: QwenChatPrompt.render(system: system, user: user), addSpecialTokens: false)
            #expect(!tokens.isEmpty)
            lines.append(
                String(
                    decoding: try encoder.encode(Line(id: item.id, system: system, user: user, tokens: tokens)),
                    as: UTF8.self))
        }
        try lines.joined(separator: "\n").write(
            to: output.appending(path: "prompts-quick-actions.jsonl"), atomically: true, encoding: .utf8)
    }
}
