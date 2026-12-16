import Foundation

/// Quick actions use the same Messages API request as cleanup, with their own prompt.
extension ClaudePolisher: TextRewriter {
    @MainActor var backend: CleanupBackend { .claude }

    func rewrite(_ rewriteRequest: RewriteRequest) async throws -> String {
        guard let key = keyStore.read() else { throw PolisherError.noAPIKey }
        let model = await MainActor.run {
            Self.model(for: rewriteRequest.action, writingModel: settings.effectiveWritingModel)
        }
        let capabilities = await models?.model(id: model)?.capabilities
        let request = try Self.request(
            key: key,
            model: model,
            system: QuickActionPrompt.system(for: rewriteRequest),
            user: QuickActionPrompt.user(for: rewriteRequest),
            capabilities: capabilities
        )
        let text = QuickActionPrompt.clean(
            try await complete(request, timing: ("quick action first token", "quick action complete")))
        guard !text.isEmpty else { throw PolisherError.unusableResponse }
        return text
    }

    /// The action's own model, or the writing model from the settings.
    static func model(for action: QuickAction, writingModel: String) -> String {
        let own = action.model.trimmingCharacters(in: .whitespacesAndNewlines)
        return own.isEmpty ? writingModel : own
    }
}
