/// Cleans up a transcript with a language model: fillers out, punctuation fixed, the
/// wording kept. Never answers or carries out what the transcript says.
protocol Polisher: Sendable {
    /// Whether cleanup is switched on and can run. Read when a dictation finishes.
    @MainActor var availability: PolisherAvailability { get }

    func polish(_ text: String, mode: Mode, vocabulary: [String]) async throws -> String
}
