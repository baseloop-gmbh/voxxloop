import Foundation
import Testing

@testable import Voxxloop

/// What the model on this Mac is not given for a quick action (SPEC section 13, Quick
/// actions on this Mac). Neither case loads a model.
struct MLXQuickActionTests {
    private let polisher = MLXPolisher(modelDirectory: URL.temporaryDirectory.appending(path: "no-model-\(UUID())"))

    @Test func aSelectionOverTheLimitIsNotGivenToTheModel() async {
        let text = String(repeating: "a", count: MLXPolisher.maximumSelection + 1)
        await #expect(throws: PolisherError.textTooLong) {
            try await polisher.rewrite(RewriteRequest(action: .fixSpelling, text: text))
        }
    }

    @Test func aSpokenCorrectionIsNotCarriedOut() async {
        var request = RewriteRequest(action: .fixSpelling, text: "Teh text.")
        request.previous = "The text."
        request.correction = "shorter"
        await #expect(throws: PolisherError.modelUnavailable) { try await polisher.rewrite(request) }
    }

    @MainActor @Test func theTextStaysOnThisMac() {
        #expect(polisher.backend == .localMLX)
        #expect(polisher.backend.isLocal)
    }
}
