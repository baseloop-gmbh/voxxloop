/// Carries out a quick action on a text with a language model.
protocol TextRewriter: Sendable {
    /// Whether quick actions can run: cleanup is switched on, the model that does them
    /// is there, and nothing keeps the text from where it would go. Read when an action
    /// starts.
    @MainActor var availability: PolisherAvailability { get }

    /// Where the selected text is processed. The overlay says so, and a spoken
    /// correction is offered only with Claude.
    @MainActor var backend: CleanupBackend { get }

    /// Returns the reworked text.
    func rewrite(_ request: RewriteRequest) async throws -> String
}
