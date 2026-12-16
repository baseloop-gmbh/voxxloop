import Foundation
import Testing

@testable import Voxxloop

/// Which backend gets a dictation, and that "local only" keeps everything on this Mac
/// (SPEC section 5, Backends and Local only).
@MainActor
struct PolisherRouterTests {
    private let settings: CleanupSettings
    private let claude = FakePolisher(result: .success("From Claude."))
    // What a backend on this Mac returns has to be what was said, cleaned up.
    private let qwen = FakePolisher(result: .success("Hello, from Qwen."))
    private let apple = FakePolisher(result: .success("Hello, from Apple."))
    private let rewriter = FakeTextRewriter()
    private let localRewriter = FakeTextRewriter(results: [.success("Local result")])
    private let corrector = FakeDictationCorrector()
    private let router: PolisherRouter
    private let rewrite = RewriteRequest(action: .fixSpelling, text: "Teh text.")

    init() throws {
        let suite = "PolisherRouterTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        settings = CleanupSettings(defaults: defaults)
        router = PolisherRouter(
            settings: settings, backends: [.claude: claude, .localMLX: qwen, .appleOnDevice: apple],
            rewriters: [.claude: rewriter, .localMLX: localRewriter], corrector: corrector,
            isKnownWord: { _ in false })
        localRewriter.backend = .localMLX
    }

    private func mode(_ backend: CleanupBackend?) -> Mode {
        var mode = Mode.standard
        mode.cleanupBackend = backend
        return mode
    }

    private func request(_ backend: CleanupBackend? = nil, transcript: String = "um hello from") -> PolishRequest {
        PolishRequest(
            transcript: transcript, mode: mode(backend), vocabulary: ["Worktrees"],
            context: CapturedContext(selection: "Selected text", clipboard: "Copied", wasShortened: false))
    }

    // MARK: Correcting a dictation

    @Test func aDictationIsCorrectedOnlyWhereItsModeUsesClaude() async throws {
        let request = { mode in CorrectionRequest(text: "Text.", transcript: "text", correction: "longer", mode: mode) }
        #expect(router.canCorrect(in: mode(nil)))
        #expect(try await router.correct(request(mode(nil))).text == "Corrected.")

        #expect(!router.canCorrect(in: mode(.localMLX)))
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.correct(request(mode(.localMLX))) }

        settings.backend = .localMLX
        #expect(!router.canCorrect(in: mode(nil)))
        #expect(router.canCorrect(in: mode(.claude)))
        settings.isLocalOnly = true
        #expect(!router.canCorrect(in: mode(.claude)))
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.correct(request(mode(.claude))) }
        #expect(corrector.requests.count == 1)
    }

    @Test func withCleanupOffNothingIsCorrected() {
        settings.isEnabled = false
        #expect(!router.canCorrect(in: mode(nil)))
    }

    // MARK: Choosing the backend

    @Test func theBackendInTheSettingsIsUsed() async throws {
        #expect(try await router.polish(request()).text == "From Claude.")
        settings.backend = .localMLX
        #expect(try await router.polish(request()).text == "Hello, from Qwen.")
        settings.backend = .appleOnDevice
        #expect(try await router.polish(request()).text == "Hello, from Apple.")
    }

    @Test func aModeCanNameItsOwnBackend() async throws {
        #expect(try await router.polish(request(.localMLX)).text == "Hello, from Qwen.")
        settings.backend = .localMLX
        #expect(try await router.polish(request(.claude)).text == "From Claude.")
    }

    @Test func availabilityIsTheChosenBackends() {
        qwen.availability = .modelNotDownloaded
        apple.availability = .appleIntelligenceUnavailable(.notEnabled)
        #expect(router.availability(in: mode(nil), writing: false) == .ready)
        #expect(router.availability(in: mode(.localMLX), writing: false) == .modelNotDownloaded)
        #expect(
            router.availability(in: mode(.appleOnDevice), writing: false)
                == .appleIntelligenceUnavailable(.notEnabled))
    }

    @Test func switchedOffCleanupIsOffForEveryBackend() {
        settings.isEnabled = false
        #expect(router.availability(in: mode(.localMLX), writing: false) == .disabled)
        #expect(router.availability == .disabled)
    }

    @Test func theChosenBackendIsPrepared() async {
        await router.prepare(for: mode(.localMLX))
        #expect(qwen.prepared == [Mode.defaultID])
        #expect(claude.prepared.isEmpty)
    }

    // MARK: On this Mac

    @Test func aBackendOnThisMacGetsNeitherSelectionNorClipboard() async throws {
        _ = try await router.polish(request(.localMLX))
        #expect(qwen.requests.first?.context == .empty)
        // With the selection gone, the dictation is cleaned up and not carried out.
        #expect(qwen.requests.first?.isWriting == false)
        #expect(!router.usesContext(in: mode(.localMLX)))

        _ = try await router.polish(request(.claude))
        #expect(claude.requests.first?.context.selection == "Selected text")
        #expect(router.usesContext(in: mode(.claude)))
    }

    @Test func theVocabularyIsWrittenIntoTheTranscriptOnlyOnThisMac() async throws {
        // The fake's answer is not this sentence, so the router rejects it; what it was asked counts.
        _ = try? await router.polish(request(.localMLX, transcript: "die worktories aufräumen"))
        #expect(qwen.polished == ["die Worktrees aufräumen"])

        // Claude corrects a misheard term itself, with the whole sentence to go by.
        _ = try await router.polish(request(.claude, transcript: "die worktories aufräumen"))
        #expect(claude.polished == ["die worktories aufräumen"])
    }

    @Test(arguments: [
        "I cannot fulfill this request.",
        "Ja, ich denke, wir sollten die Veröffentlichung auf Freitag verschieben.",
    ])
    func otherWordsThanWhatWasSaidAreNotInserted(_ output: String) async {
        let stray = FakePolisher(result: .success(output))
        let router = PolisherRouter(
            settings: settings, backends: [.localMLX: stray], rewriters: [:], isKnownWord: { _ in false })
        let said = "uh yeah so I think we should push the release to friday"

        await #expect(throws: PolisherError.unusableResponse) {
            try await router.polish(request(.localMLX, transcript: said))
        }
    }

    @Test func claudeMayWriteOtherWords() async throws {
        // A mode may ask Claude for another language; that is not this guard's business.
        #expect(try await router.polish(request(.claude, transcript: "guten Morgen zusammen")).text == "From Claude.")
    }

    @Test func writingNeedsTheAPI() async {
        #expect(router.availability(in: mode(.localMLX), writing: true) == .needsAPIBackend)
        #expect(router.availability(in: mode(.claude), writing: true) == .ready)

        var writing = request(.localMLX)
        writing.fromInstruction = true
        await #expect(throws: PolisherError.modelUnavailable) { try await router.polish(writing) }
        #expect(qwen.requests.isEmpty)
    }

    // MARK: Local only

    @Test func localOnlyNeverCallsTheAPI() async throws {
        settings.isLocalOnly = true
        settings.backend = .localMLX

        // The mode asks for Claude and gets the backend on this Mac from the settings.
        #expect(try await router.polish(request(.claude)).text == "Hello, from Qwen.")
        #expect(try await router.polish(request(nil)).text == "Hello, from Qwen.")
        // A mode's own backend on this Mac is kept.
        #expect(try await router.polish(request(.appleOnDevice)).text == "Hello, from Apple.")
        await router.prepare(for: mode(.claude))

        #expect(claude.requests.isEmpty)
        #expect(claude.prepared.isEmpty)
        #expect(!router.usesContext(in: mode(.claude)))
    }

    @Test func localOnlyWithoutABackendOnThisMacCleansUpNothing() async {
        settings.isLocalOnly = true
        settings.backend = .claude

        #expect(router.availability(in: mode(nil), writing: false) == .blockedByLocalOnly)
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.polish(request()) }
        #expect(claude.requests.isEmpty)
        // A mode that names a backend on this Mac still works.
        #expect(router.availability(in: mode(.localMLX), writing: false) == .ready)
    }

    @Test func localOnlySwitchesWritingOff() {
        settings.isLocalOnly = true
        #expect(router.availability(in: mode(.claude), writing: true) == .blockedByLocalOnly)
        settings.backend = .localMLX
        #expect(router.availability(in: mode(.claude), writing: true) == .blockedByLocalOnly)
    }

    // MARK: Quick actions

    @Test func quickActionsFollowTheBackendInTheSettings() async throws {
        #expect(router.availability == .ready)
        #expect(try await router.rewrite(rewrite) == "Result")

        rewriter.availability = .noAPIKey
        #expect(router.availability == .noAPIKey)
    }

    @Test func quickActionsRunOnThisMacWithTheModelThere() async throws {
        settings.backend = .localMLX
        #expect(router.backend == .localMLX)
        #expect(router.availability == .ready)
        #expect(try await router.rewrite(rewrite) == "Local result")
        #expect(rewriter.requests.isEmpty)

        localRewriter.availability = .modelNotDownloaded
        #expect(router.availability == .modelNotDownloaded)
    }

    @Test func quickActionsDoNotRunWithApplesModel() async {
        settings.backend = .appleOnDevice
        #expect(router.availability == .needsAPIBackend)
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.rewrite(rewrite) }
        #expect(rewriter.requests.isEmpty)
        #expect(localRewriter.requests.isEmpty)
    }

    @Test func localOnlyKeepsQuickActionsOnThisMac() async throws {
        settings.isLocalOnly = true
        // Claude is chosen: nothing may go there, and nothing on this Mac is chosen.
        #expect(router.availability == .blockedByLocalOnly)
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.rewrite(rewrite) }

        settings.backend = .appleOnDevice
        #expect(router.availability == .blockedByLocalOnly)
        await #expect(throws: PolisherError.blockedByLocalOnly) { try await router.rewrite(rewrite) }

        settings.backend = .localMLX
        #expect(router.availability == .ready)
        #expect(try await router.rewrite(rewrite) == "Local result")
        #expect(rewriter.requests.isEmpty)
    }
}
