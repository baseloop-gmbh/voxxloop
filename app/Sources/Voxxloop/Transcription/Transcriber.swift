/// Speech to text. Implementations keep their model in memory between dictations.
protocol Transcriber: Sendable {
    /// Downloads `model` if needed and loads it in place of the one loaded before.
    /// Reports progress through `onStatus`, which may be called from any thread.
    func prepare(model: String, onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws

    /// Transcribes 16 kHz mono float samples. `hints` are terms the model should
    /// expect, passed as a prompt where the engine supports it.
    func transcribe(_ audio: [Float], language: Language?, hints: [String]) async throws -> Transcription
}
