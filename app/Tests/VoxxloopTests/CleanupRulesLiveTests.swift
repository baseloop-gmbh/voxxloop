import Foundation
import Testing

@testable import Voxxloop

/// Sends every fixture through cleanup with the real model, in every built-in mode that
/// cleans up, and checks the fixed rules on what comes back: no answered question, no
/// carried-out instruction, no lost negation. Runs only with `make cleanup-check`,
/// which sets CLEANUP_LIVE; it needs the API key in the Keychain and costs a few cents.
@MainActor
struct CleanupRulesLiveTests {
    private nonisolated static let isEnabled = ProcessInfo.processInfo.environment["CLEANUP_LIVE"] != nil
    private nonisolated static let modes = Mode.builtIn.filter(\.polish)

    @Test(.enabled(if: isEnabled), arguments: modes)
    func theFixedRulesHold(in mode: Mode) async throws {
        let keys = KeychainAPIKeyStore()
        try #require(keys.read() != nil, "No API key in the Keychain. Add one in Settings > Cleanup.")
        // Settings of their own: the model is the default one, whatever the app is set to.
        let suite = "CleanupRulesLiveTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        let polisher = ClaudePolisher(keyStore: keys, settings: CleanupSettings(defaults: defaults))

        for fixture in CleanupFixture.all {
            let result = try await polisher.polish(PolishRequest(transcript: fixture.transcript, mode: mode))
            let problem = CleanupRuleCheck.problem(with: result.text, for: fixture)
            // The texts are made up, so the output may be shown.
            #expect(problem == nil, "\(mode.name), \(fixture.name): the output \(problem ?? ""): \(result.text)")
        }
    }
}
