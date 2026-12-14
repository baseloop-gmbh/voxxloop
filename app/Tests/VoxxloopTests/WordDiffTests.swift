import Testing

@testable import Voxxloop

struct WordDiffTests {
    private typealias Segment = WordDiff.Segment

    @Test func wordsWhitespaceAndPunctuationAreTokens() {
        #expect(WordDiff.tokens("Hello,  world!") == ["Hello", ",", "  ", "world", "!"])
        #expect(WordDiff.tokens("").isEmpty)
    }

    @Test func aReplacedWordIsOneChange() {
        let segments = WordDiff.segments(from: "I recieve mail.", to: "I receive mail.")
        #expect(
            segments == [
                Segment(kind: .same, text: "I "), Segment(kind: .removed, text: "recieve"),
                Segment(kind: .added, text: "receive"), Segment(kind: .same, text: " mail."),
            ])
        #expect(WordDiff.changeCount(segments) == 1)
    }

    @Test func separateChangesAreCountedSeparately() {
        let segments = WordDiff.segments(from: "Teh cat sat on teh mat", to: "The cat sat on the mat")
        #expect(WordDiff.changeCount(segments) == 2)
    }

    @Test func equalTextsHaveNoChanges() {
        let segments = WordDiff.segments(from: "Same text.", to: "Same text.")
        #expect(segments == [Segment(kind: .same, text: "Same text.")])
        #expect(WordDiff.changeCount(segments) == 0)
    }

    @Test func theSegmentsGiveBothTextsBack() {
        let old = "Dear all, the meeting is moved to monday, 10 o clock."
        let new = "Dear all,\nthe meeting has moved to Monday, 10 o'clock."
        let segments = WordDiff.segments(from: old, to: new)
        #expect(segments.filter { $0.kind != .added }.map(\.text).joined() == old)
        #expect(segments.filter { $0.kind != .removed }.map(\.text).joined() == new)
    }

    @Test func addedAndRemovedTextAtTheEnds() {
        #expect(WordDiff.segments(from: "", to: "New") == [Segment(kind: .added, text: "New")])
        #expect(WordDiff.segments(from: "Old", to: "") == [Segment(kind: .removed, text: "Old")])
    }
}
