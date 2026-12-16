@testable import Voxxloop

@MainActor
final class FakeDictationCorrector: DictationCorrector {
    var isAvailable: Bool
    /// The results of the requests, in order; the last one repeats.
    var results: [Result<String, any Error>]
    private let gate: Gate?
    private(set) var requests: [CorrectionRequest] = []

    /// - Parameter gate: Holds every request until the test opens it.
    init(isAvailable: Bool = true, results: [Result<String, any Error>] = [.success("Corrected.")], gate: Gate? = nil) {
        self.isAvailable = isAvailable
        self.results = results
        self.gate = gate
    }

    func canCorrect(in mode: Mode) -> Bool { isAvailable }

    func correct(_ request: CorrectionRequest) async throws -> PolishResult {
        requests.append(request)
        let result = results[min(requests.count, results.count) - 1]
        await gate?.wait()
        return PolishResult(text: try result.get(), model: "writing-model")
    }
}
