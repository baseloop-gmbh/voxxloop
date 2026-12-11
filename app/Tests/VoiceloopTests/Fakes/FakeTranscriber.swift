@testable import Voiceloop

actor FakeTranscriber: Transcriber {
    private let result: Result<String, any Error>
    private let prepareError: (any Error)?
    private let gate: Gate?

    private(set) var transcribeCount = 0
    private(set) var lastLanguage: Language?

    /// - Parameter gate: If set, `transcribe` waits until the gate is opened.
    init(
        result: Result<String, any Error> = .success(" Hello world.\n"), prepareError: (any Error)? = nil,
        gate: Gate? = nil
    ) {
        self.result = result
        self.prepareError = prepareError
        self.gate = gate
    }

    func prepare(onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws {
        onStatus(.downloading(0.5))
        if let prepareError { throw prepareError }
        onStatus(.ready)
    }

    func transcribe(_ audio: [Float], language: Language?) async throws -> String {
        transcribeCount += 1
        lastLanguage = language
        await gate?.wait()
        return try result.get()
    }
}
