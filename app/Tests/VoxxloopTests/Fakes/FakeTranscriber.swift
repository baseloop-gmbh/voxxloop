@testable import Voxxloop

actor FakeTranscriber: Transcriber {
    private let result: Result<String, any Error>
    private let prepareError: (any Error)?
    private let gate: Gate?
    private let languages: [String]

    private(set) var transcribeCount = 0
    private(set) var lastLanguage: Language?
    private(set) var lastHints: [String] = []
    private(set) var preparedModels: [String] = []

    /// - Parameter gate: If set, `transcribe` waits until the gate is opened.
    init(
        result: Result<String, any Error> = .success(" Hello world.\n"), prepareError: (any Error)? = nil,
        gate: Gate? = nil, languages: [String] = []
    ) {
        self.languages = languages
        self.result = result
        self.prepareError = prepareError
        self.gate = gate
    }

    func prepare(model: String, onStatus: @escaping @Sendable (TranscriberStatus) -> Void) async throws {
        preparedModels.append(model)
        onStatus(.downloading(0.5))
        if let prepareError { throw prepareError }
        onStatus(.ready)
    }

    func transcribe(_ audio: [Float], language: Language?, hints: [String]) async throws -> Transcription {
        transcribeCount += 1
        lastLanguage = language
        lastHints = hints
        await gate?.wait()
        return Transcription(text: try result.get(), languages: languages)
    }
}
