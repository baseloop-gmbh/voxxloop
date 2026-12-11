/// Cleans up a transcript with a language model: fillers out, punctuation fixed, the
/// wording kept. With context in a mode that allows it, carries out what the transcript
/// asks about the context, such as writing a reply.
protocol Polisher: Sendable {
    /// Whether cleanup is switched on and can run. Read when a dictation starts and
    /// finishes.
    @MainActor var availability: PolisherAvailability { get }

    func polish(_ request: PolishRequest) async throws -> PolishResult
}
