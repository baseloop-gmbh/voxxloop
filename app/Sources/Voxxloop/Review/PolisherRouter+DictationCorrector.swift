/// A dictation is corrected where its mode is cleaned up, if that is Claude. A mode without
/// cleanup counts as its backend says: it has none of its own, so the one in the settings.
extension PolisherRouter: DictationCorrector {
    @MainActor func canCorrect(in mode: Mode) -> Bool {
        availability(in: mode, writing: true) == .ready && corrector?.canCorrect(in: mode) == true
    }

    func correct(_ request: CorrectionRequest) async throws -> PolishResult {
        // Asked again here, so that no path around `canCorrect` reaches the API.
        switch await availability(in: request.mode, writing: true) {
        case .ready: break
        case .noAPIKey: throw PolisherError.noAPIKey
        default: throw PolisherError.blockedByLocalOnly
        }
        guard let corrector else { throw PolisherError.modelUnavailable }
        return try await corrector.correct(request)
    }
}
