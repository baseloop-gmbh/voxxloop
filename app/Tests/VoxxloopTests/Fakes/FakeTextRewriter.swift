@testable import Voxxloop

@MainActor
final class FakeTextRewriter: TextRewriter {
    var availability: PolisherAvailability
    var backend: CleanupBackend = .claude
    /// The results of the requests, in order; the last one repeats.
    var results: [Result<String, any Error>]
    private let gate: Gate?
    private let delay: Duration
    private(set) var requests: [RewriteRequest] = []

    /// - Parameter gate: Holds every request until the test opens it.
    /// - Parameter delay: How long every request takes; ends early when it is cancelled.
    init(
        availability: PolisherAvailability = .ready, results: [Result<String, any Error>] = [.success("Result")],
        gate: Gate? = nil, delay: Duration = .zero
    ) {
        self.delay = delay
        self.availability = availability
        self.results = results
        self.gate = gate
    }

    func rewrite(_ request: RewriteRequest) async throws -> String {
        requests.append(request)
        let result = results[min(requests.count, results.count) - 1]
        await gate?.wait()
        if delay > .zero {
            try await Task.sleep(for: delay)
        }
        return try result.get()
    }
}
