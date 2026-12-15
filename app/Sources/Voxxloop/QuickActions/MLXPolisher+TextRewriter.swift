import Foundation

/// Quick actions with the cleanup model on this Mac (SPEC section 13, Quick actions on
/// this Mac). The prompt is the one Claude gets; the model is smaller, so the text is
/// limited and a spoken correction is not offered.
extension MLXPolisher: TextRewriter {
    /// The longest selection, in characters. The model writes about 200 characters a
    /// second on a fast Mac and half of that on a slow one; more text than this would
    /// not be done within the time a quick action has.
    static let maximumSelection = 3_000
    /// An action that explains or drafts writes more than it was given.
    private static let minimumTokens = 512
    /// Again asks for another version; without this it would be the same text.
    private static let repeatTemperature: Float = 0.6

    @MainActor var availability: PolisherAvailability {
        availability(in: .standard, writing: false)
    }

    @MainActor var backend: CleanupBackend { .localMLX }

    func rewrite(_ request: RewriteRequest) async throws -> String {
        // A correction is said to Claude only; nothing here asks for one.
        guard !request.isRefinement else { throw PolisherError.modelUnavailable }
        guard request.text.count <= Self.maximumSelection else { throw PolisherError.textTooLong }

        // No vocabulary: a small model writes listed terms into texts they do not belong in.
        var request = request
        request.vocabulary = []
        let prompt = QwenChatPrompt.render(
            system: QuickActionPrompt.system(for: request), user: QuickActionPrompt.user(for: request))
        let output = try await generate(
            prompt: prompt,
            // A token is three to four characters, so this leaves room for a text that
            // grows, as a translation into German does.
            maxTokens: max(Self.minimumTokens, request.text.count),
            temperature: request.isRepeat ? Self.repeatTemperature : 0,
            timing: ("local quick action first token", "local quick action complete"))
        // Cut off at the limit: half a text must not replace a whole one.
        guard !output.reachedLimit else { throw PolisherError.unusableResponse }

        let text = QuickActionPrompt.clean(output.text)
        guard !text.isEmpty else { throw PolisherError.unusableResponse }
        return text
    }
}
