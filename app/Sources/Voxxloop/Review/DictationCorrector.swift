/// Applies a spoken correction to a dictation.
protocol DictationCorrector: Sendable {
    /// Whether a dictation in this mode can be corrected. Only Claude is asked to: a
    /// correction is an instruction, and the models on this Mac follow those too poorly.
    @MainActor func canCorrect(in mode: Mode) -> Bool

    /// Returns the whole corrected text.
    func correct(_ request: CorrectionRequest) async throws -> PolishResult
}
