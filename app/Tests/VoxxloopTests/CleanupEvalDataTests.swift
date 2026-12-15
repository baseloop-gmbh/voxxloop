import Testing

@testable import Voxxloop

/// Which kept dictations `make eval-cleanup` measures a model on this Mac against.
struct CleanupEvalDataTests {
    @Test func aModelIsNotMeasuredAgainstItsOwnText() {
        #expect(CleanupEvalData.isReference(cleanedUpBy: "claude-haiku-5-5"))
        // Kept before the history named the model.
        #expect(CleanupEvalData.isReference(cleanedUpBy: nil))
        #expect(!CleanupEvalData.isReference(cleanedUpBy: AppleIntelligence.modelName))
        if let qwen = CleanupModel.qwen {
            #expect(!CleanupEvalData.isReference(cleanedUpBy: qwen.name))
        }
    }
}
