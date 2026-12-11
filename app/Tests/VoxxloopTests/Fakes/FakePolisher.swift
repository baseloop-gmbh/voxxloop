@testable import Voxxloop

@MainActor
final class FakePolisher: Polisher {
    var availability: PolisherAvailability
    private let result: Result<String, any Error>
    private let delay: Duration
    private(set) var requests: [PolishRequest] = []

    var polished: [String] { requests.map(\.transcript) }
    var vocabularies: [[String]] { requests.map(\.vocabulary) }

    init(
        availability: PolisherAvailability = .ready,
        result: Result<String, any Error> = .success("Hello, world."),
        delay: Duration = .zero
    ) {
        self.availability = availability
        self.result = result
        self.delay = delay
    }

    func polish(_ request: PolishRequest) async throws -> String {
        requests.append(request)
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        return try result.get()
    }
}
