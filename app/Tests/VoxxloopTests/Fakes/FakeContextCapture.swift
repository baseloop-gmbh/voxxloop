@testable import Voxxloop

@MainActor
final class FakeContextCapture: ContextCapture {
    private let context: CapturedContext
    private let stillSelected: Bool
    private(set) var options: [ContextOptions] = []

    /// - Parameter stillSelected: Whether the selection is still active when the text
    ///   is inserted; `false` as if the user clicked into the reply field.
    init(_ context: CapturedContext = .empty, stillSelected: Bool = false) {
        self.context = context
        self.stillSelected = stillSelected
    }

    func isStillSelected(_ selection: String) -> Bool {
        stillSelected
    }

    func capture(_ options: ContextOptions) async -> CapturedContext {
        self.options.append(options)
        return context
    }
}
