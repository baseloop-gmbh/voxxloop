@testable import Voxxloop

@MainActor
final class FakePolisher: Polisher {
    var availability: PolisherAvailability
    /// What is answered when asked whether a text can be written; `nil` for `availability`.
    var writingAvailability: PolisherAvailability?
    var usesContext = true
    /// The model the results name.
    var model: String?
    /// The chosen model the results say was not found.
    var missingModel: String?
    private let result: Result<String, any Error>
    private let delay: Duration
    private let kind: PolishResult.Kind
    private(set) var requests: [PolishRequest] = []
    /// The modes `prepare` was called for.
    private(set) var prepared: [Mode.ID] = []

    var polished: [String] { requests.map(\.transcript) }
    var vocabularies: [[String]] { requests.map(\.vocabulary) }

    init(
        availability: PolisherAvailability = .ready,
        result: Result<String, any Error> = .success("Hello, world."),
        delay: Duration = .zero,
        kind: PolishResult.Kind = .cleaned
    ) {
        self.kind = kind
        self.availability = availability
        self.result = result
        self.delay = delay
    }

    func availability(in mode: Mode, writing: Bool) -> PolisherAvailability {
        writing ? writingAvailability ?? availability : availability
    }

    func usesContext(in mode: Mode) -> Bool { usesContext }

    func prepare(for mode: Mode) async {
        prepared.append(mode.id)
    }

    func polish(_ request: PolishRequest) async throws -> PolishResult {
        requests.append(request)
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        return PolishResult(text: try result.get(), kind: kind, model: model, missingModel: missingModel)
    }
}
