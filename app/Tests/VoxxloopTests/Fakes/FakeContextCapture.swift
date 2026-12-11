@testable import Voxxloop

@MainActor
final class FakeContextCapture: ContextCapture {
    private let context: CapturedContext
    private(set) var options: [ContextOptions] = []

    init(_ context: CapturedContext = .empty) {
        self.context = context
    }

    func capture(_ options: ContextOptions) async -> CapturedContext {
        self.options.append(options)
        return context
    }
}
