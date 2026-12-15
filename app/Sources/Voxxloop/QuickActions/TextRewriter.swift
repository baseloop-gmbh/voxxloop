/// Carries out a quick action on a text with a language model.
protocol TextRewriter: Sendable {
    /// Whether quick actions can run: Claude is switched on and has a key, and nothing
    /// keeps the text on this Mac. Read when an action starts.
    @MainActor var availability: PolisherAvailability { get }

    /// Returns the reworked text.
    func rewrite(_ request: RewriteRequest) async throws -> String
}
