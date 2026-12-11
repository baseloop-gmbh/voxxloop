@testable import Voxxloop

@MainActor
final class FakePolisher: Polisher {
    var availability: PolisherAvailability
    private let result: Result<String, any Error>
    private let delay: Duration
    private let kind: PolishResult.Kind
    private(set) var requests: [PolishRequest] = []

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

    func polish(_ request: PolishRequest) async throws -> PolishResult {
        requests.append(request)
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        return PolishResult(text: try result.get(), kind: kind)
    }
}
