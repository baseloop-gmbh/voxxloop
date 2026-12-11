@testable import Voxxloop

@MainActor
final class FakePolisher: Polisher {
    var availability: PolisherAvailability
    private let result: Result<String, any Error>
    private let delay: Duration
    private(set) var polished: [String] = []
    private(set) var vocabularies: [[String]] = []

    init(
        availability: PolisherAvailability = .ready,
        result: Result<String, any Error> = .success("Hello, world."),
        delay: Duration = .zero
    ) {
        self.availability = availability
        self.result = result
        self.delay = delay
    }

    func polish(_ text: String, mode: Mode, vocabulary: [String]) async throws -> String {
        polished.append(text)
        vocabularies.append(vocabulary)
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        return try result.get()
    }
}
