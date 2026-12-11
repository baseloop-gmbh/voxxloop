import Testing

@testable import Voiceloop

struct LeadingSpaceTests {
    @Test(arguments: [
        (CursorContext.atStart, false),
        (.after(" "), false),
        (.after("\n"), false),
        (.after("("), false),
        (.after("„"), false),
        (.after("d"), true),
        (.after("."), true),
        (.after("5"), true),
    ])
    func dependsOnTheCharacterBeforeTheCursor(_ context: CursorContext, _ expected: Bool) {
        #expect(LeadingSpace.isNeeded(before: "Hello", context: context, whenUnknown: false) == expected)
    }

    @Test func unknownContextFollowsTheCaller() {
        #expect(LeadingSpace.isNeeded(before: "Hello", context: .unknown, whenUnknown: true))
        #expect(!LeadingSpace.isNeeded(before: "Hello", context: .unknown, whenUnknown: false))
    }

    @Test(arguments: [", and then", ". Next", "?", " already spaced", ""])
    func textThatAttachesOrIsSpacedGetsNoSpace(_ text: String) {
        #expect(!LeadingSpace.isNeeded(before: text, context: .after("d"), whenUnknown: true))
    }
}
