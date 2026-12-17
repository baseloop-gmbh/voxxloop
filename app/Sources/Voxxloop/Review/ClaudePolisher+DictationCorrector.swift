import Foundation

/// A correction uses the same Messages API request as cleanup, with its own prompt and the
/// model for replies and rewrites.
extension ClaudePolisher: DictationCorrector {
    @MainActor func canCorrect(in mode: Mode) -> Bool {
        availability(in: mode, writing: true) == .ready
    }

    func correct(_ correction: CorrectionRequest) async throws -> PolishResult {
        guard let key = keyStore.read() else { throw PolisherError.noAPIKey }
        let own = correction.mode.writingModel.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = own.isEmpty ? await settings.effectiveWritingModel : own
        let capabilities = await models?.model(id: model)?.capabilities
        let request = try Self.request(
            key: key,
            model: model,
            system: CorrectionPrompt.system(for: correction),
            user: CorrectionPrompt.user(for: correction),
            capabilities: capabilities,
            // The user is waiting, as for cleanup.
            avoidsThinking: true
        )
        let output = try await complete(request, timing: ("correction first token", "correction complete"))
        let text = IntroductionLine.removed(
            from: CorrectionPrompt.clean(output),
            sources: [correction.transcript, correction.text, correction.correction])
        guard !text.isEmpty else { throw PolisherError.unusableResponse }
        return PolishResult(text: text, model: model)
    }
}
