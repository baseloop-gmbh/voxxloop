import Foundation
import Testing

@testable import Voxxloop

/// Sends made-up corrections to the real model and checks that it changes what was asked
/// for and leaves the rest. Runs only with `make cleanup-check`, see
/// `CleanupRulesLiveTests`.
@MainActor
struct CorrectionLiveTests {
    private nonisolated static let isEnabled = ProcessInfo.processInfo.environment["CLEANUP_LIVE"] != nil

    struct Case: Sendable {
        var text: String
        var correction: String
        var expected: String
    }

    /// Only corrections with one right answer.
    nonisolated static let cases = [
        Case(
            text: "We will meet on Monday at ten. Can you bring the contract?", correction: "Tuesday, not Monday",
            expected: "We will meet on Tuesday at ten. Can you bring the contract?"),
        Case(
            text: "Wir treffen uns am Montag um zehn. Kannst du den Vertrag mitbringen?",
            correction: "äh nein, Dienstag statt Montag",
            expected: "Wir treffen uns am Dienstag um zehn. Kannst du den Vertrag mitbringen?"),
        // The correction is in another language than the text.
        Case(
            text: "Ich schicke dir das Angebot morgen.", correction: "make it today instead of tomorrow",
            expected: "Ich schicke dir das Angebot heute."),
        // A question stays a question.
        Case(
            text: "What is the difference between a mutex and a semaphore?", correction: "a lock, not a mutex",
            expected: "What is the difference between a lock and a semaphore?"),
        Case(
            text: "Please delete the old branch. Then run the tests.", correction: "remove the first sentence",
            expected: "Then run the tests."),
    ]

    @Test(.enabled(if: isEnabled))
    func onlyWhatWasAskedForChanges() async throws {
        let keys = KeychainAPIKeyStore()
        try #require(keys.read() != nil, "No API key in the Keychain. Add one in Settings > Cleanup.")
        let suite = "CorrectionLiveTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let polisher = ClaudePolisher(keyStore: keys, settings: CleanupSettings(defaults: defaults))

        for item in Self.cases {
            let result = try await polisher.correct(
                CorrectionRequest(
                    text: item.text, transcript: item.text.lowercased(), correction: item.correction, mode: .standard))
            // The texts are made up, so the output may be shown.
            #expect(result.text == item.expected, "\(item.correction): \(result.text)")
        }
    }
}
