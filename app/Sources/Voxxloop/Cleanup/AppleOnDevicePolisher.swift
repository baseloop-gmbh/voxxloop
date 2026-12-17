import Foundation

#if canImport(FoundationModels)
    import FoundationModels
#endif

/// Cleans up with Apple's own model on this Mac (FoundationModels, macOS 26 and later).
/// Nothing to download and nothing leaves the Mac, but the model is small: this is the
/// basic cleanup (SPEC section 5, Cleanup on this Mac).
actor AppleOnDevicePolisher: Polisher {
    private let issue: @Sendable () -> AppleIntelligenceIssue?
    /// The session that was warmed up when the recording started; kept so that the
    /// model stays in memory until the transcript is there.
    private var warm: AnyObject?

    init(issue: @escaping @Sendable () -> AppleIntelligenceIssue? = { AppleIntelligence.issue }) {
        self.issue = issue
    }

    @MainActor func availability(in mode: Mode, writing: Bool) -> PolisherAvailability {
        guard !writing else { return .needsAPIBackend }
        return issue().map(PolisherAvailability.appleIntelligenceUnavailable) ?? .ready
    }

    @MainActor func usesContext(in mode: Mode) -> Bool { false }

    func prepare(for mode: Mode) async {
        #if canImport(FoundationModels)
            guard #available(macOS 26.0, *), issue() == nil else { return }
            let session = LanguageModelSession(model: Self.model)
            session.prewarm()
            warm = session
        #endif
    }

    func polish(_ request: PolishRequest) async throws -> PolishResult {
        #if canImport(FoundationModels)
            guard #available(macOS 26.0, *), issue() == nil else { throw PolisherError.modelUnavailable }
            defer { warm = nil }
            let start = ContinuousClock.now
            // A session of its own for every dictation: nothing of the last one is context.
            let session = LanguageModelSession(
                model: Self.model, instructions: SmallModelCleanupPrompt.system(for: request))
            let output: String
            do {
                output = try await session.respond(
                    to: SmallModelCleanupPrompt.user(transcript: request.transcript),
                    // Greedy: the same dictation gives the same text.
                    options: GenerationOptions(samplingMode: .greedy)
                ).content
            } catch is CancellationError {
                throw PolisherError.timedOut
            } catch {
                // A guardrail, a text too long for the model, a language it does not
                // know: the transcript is inserted as it was said.
                Log.cleanup.error("Apple cleanup failed: \(String(describing: type(of: error)), privacy: .public)")
                throw PolisherError.unusableResponse
            }
            Log.timing("apple cleanup complete", since: start, logger: Log.cleanup)

            let text = IntroductionLine.removed(
                from: SmallModelCleanupPrompt.clean(output), sources: [request.transcript])
            guard !text.isEmpty else { throw PolisherError.unusableResponse }
            return PolishResult(text: text, model: AppleIntelligence.modelName)
        #else
            throw PolisherError.modelUnavailable
        #endif
    }

    #if canImport(FoundationModels)
        /// The default guardrails refuse harmless dictations now and then. These are the
        /// ones Apple offers for reworking text the user wrote themselves.
        @available(macOS 26.0, *)
        private static var model: SystemLanguageModel {
            SystemLanguageModel(guardrails: .permissiveContentTransformations)
        }
    #endif
}
