/// Picks the backend for each request from the mode and the Cleanup settings, and keeps
/// every request on this Mac while "local only" is on (SPEC section 5, Backends). The
/// rest of the app talks to it as to one polisher and does not learn about backends.
final class PolisherRouter: Polisher, TextRewriter {
    private let settings: CleanupSettings
    private let backends: [CleanupBackend: any Polisher]
    private let rewriters: [CleanupBackend: any TextRewriter]
    let corrector: (any DictationCorrector)?
    private let isKnownWord: @MainActor (String) -> Bool

    /// - Parameter backends: The polisher of each backend. A backend without one cannot
    ///   be used.
    /// - Parameter rewriters: What carries out quick actions for a backend. A backend
    ///   without one does not run them.
    /// - Parameter corrector: What applies a spoken correction to a dictation, with Claude.
    init(
        settings: CleanupSettings, backends: [CleanupBackend: any Polisher],
        rewriters: [CleanupBackend: any TextRewriter],
        corrector: (any DictationCorrector)? = nil,
        isKnownWord: @escaping @MainActor (String) -> Bool = KnownWords.contains
    ) {
        self.settings = settings
        self.backends = backends
        self.rewriters = rewriters
        self.corrector = corrector
        self.isKnownWord = isKnownWord
    }

    // MARK: Polisher

    @MainActor func availability(in mode: Mode, writing: Bool) -> PolisherAvailability {
        guard settings.isEnabled else { return .disabled }
        guard let backend = settings.backend(for: mode) else { return .blockedByLocalOnly }
        // Writing stays with the API: a small model writes too poorly from an instruction.
        if writing, backend.isLocal {
            return settings.isLocalOnly ? .blockedByLocalOnly : .needsAPIBackend
        }
        return backends[backend]?.availability(in: mode, writing: writing) ?? .disabled
    }

    @MainActor func usesContext(in mode: Mode) -> Bool {
        guard let backend = settings.backend(for: mode), !backend.isLocal else { return false }
        return backends[backend]?.usesContext(in: mode) ?? false
    }

    func prepare(for mode: Mode) async {
        guard let backend = await settings.backend(for: mode) else { return }
        await backends[backend]?.prepare(for: mode)
    }

    func polish(_ request: PolishRequest) async throws -> PolishResult {
        guard let backend = await settings.backend(for: request.mode) else {
            throw PolisherError.blockedByLocalOnly
        }
        guard let polisher = backends[backend] else { throw PolisherError.modelUnavailable }
        guard backend.isLocal else { return try await polisher.polish(request) }

        // Writing stays with the API; `availability` says so before anything is recorded.
        guard !request.fromInstruction else { throw PolisherError.modelUnavailable }
        var request = request
        // Nothing but what was said goes to a model on this Mac, so a selection is
        // never answered there either: the dictation is cleaned up.
        request.context = .empty
        request.transcript = await corrected(request.transcript, hints: request.vocabulary)
        let result = try await polisher.polish(request)
        guard PolishGuard.keepsWording(result.text, of: request.transcript) else {
            // A translation or a refusal instead of the dictation.
            Log.cleanup.info("Cleanup output rejected: not the words that were said")
            throw PolisherError.unusableResponse
        }
        return result
    }

    /// No small model writes a misheard term right, so the vocabulary is applied before
    /// the model (SPEC section 4, Vocabulary).
    @MainActor private func corrected(_ transcript: String, hints: [String]) -> String {
        VocabularyCorrector.correct(transcript, hints: hints, isKnownWord: isKnownWord)
    }

    // MARK: TextRewriter

    /// Quick actions have no mode: they run where the settings clean up. Apple's model
    /// does not run them; it translates and refuses where it should not.
    @MainActor var backend: CleanupBackend { settings.backend }

    @MainActor var availability: PolisherAvailability {
        guard settings.isEnabled else { return .disabled }
        let backend = settings.backend
        if settings.isLocalOnly, !backend.isLocal { return .blockedByLocalOnly }
        guard let rewriter = rewriters[backend] else {
            return settings.isLocalOnly ? .blockedByLocalOnly : .needsAPIBackend
        }
        return rewriter.availability
    }

    func rewrite(_ request: RewriteRequest) async throws -> String {
        // Asked again here, so that no path around `availability` reaches the API.
        let (availability, backend) = await (availability, backend)
        guard availability != .blockedByLocalOnly, availability != .needsAPIBackend,
            let rewriter = rewriters[backend]
        else { throw PolisherError.blockedByLocalOnly }
        return try await rewriter.rewrite(request)
    }
}
