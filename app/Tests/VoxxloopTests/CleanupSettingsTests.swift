import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct CleanupSettingsTests {
    private let suite = "CleanupSettingsTests-\(UUID().uuidString)"

    private func makeDefaults() throws -> UserDefaults {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    private func mode(_ backend: CleanupBackend?) -> Mode {
        var mode = Mode.standard
        mode.cleanupBackend = backend
        return mode
    }

    @Test func claudeIsTheBackendUntilAnotherIsChosen() throws {
        let settings = CleanupSettings(defaults: try makeDefaults())
        #expect(settings.backend == .claude)
        #expect(!settings.isLocalOnly)
    }

    @Test func backendAndLocalOnlyAreKept() throws {
        let defaults = try makeDefaults()
        let settings = CleanupSettings(defaults: defaults)
        settings.backend = .appleOnDevice
        settings.isLocalOnly = true

        let again = CleanupSettings(defaults: defaults)
        #expect(again.backend == .appleOnDevice)
        #expect(again.isLocalOnly)
    }

    @Test func anUnknownBackendFallsBackToClaude() throws {
        let defaults = try makeDefaults()
        defaults.set("some-later-backend", forKey: "cleanupBackend")
        #expect(CleanupSettings(defaults: defaults).backend == .claude)
    }

    @Test(arguments: [
        // global, local only, the mode's own, expected
        (CleanupBackend.claude, false, CleanupBackend?.none, CleanupBackend?.some(.claude)),
        (.claude, false, .localMLX, .localMLX),
        (.localMLX, false, .claude, .claude),
        (.localMLX, true, .claude, .localMLX),
        (.appleOnDevice, true, nil, .appleOnDevice),
        (.localMLX, true, .appleOnDevice, .appleOnDevice),
        (.claude, true, nil, nil),
        (.claude, true, .claude, nil),
        (.claude, true, .localMLX, .localMLX),
    ])
    func theBackendOfAMode(
        _ global: CleanupBackend, _ localOnly: Bool, _ own: CleanupBackend?, _ expected: CleanupBackend?
    ) throws {
        let settings = CleanupSettings(defaults: try makeDefaults())
        settings.backend = global
        settings.isLocalOnly = localOnly
        #expect(settings.backend(for: mode(own)) == expected)
    }
}
