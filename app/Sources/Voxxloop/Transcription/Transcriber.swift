/// Speech to text. Implementations keep their model in memory between dictations.
protocol Transcriber: Sendable {
    /// Downloads the model if needed and loads it. Reports progress through `onStatus`,
    /// which may be called from any thread.
    func prepare(onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws

    /// Transcribes 16 kHz mono float samples.
    func transcribe(_ audio: [Float], language: Language?) async throws -> String
}
