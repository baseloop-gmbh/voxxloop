import SwiftUI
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

    @Test func aCleanedUpTextIsNotARewrite() {
        let segments = WordDiff.segments(
            from: "Also ich bin, äh, nicht damit einverstanden, dass wir das so machen",
            to: "Ich bin nicht damit einverstanden, dass wir das so machen.")
        #expect(!WordDiff.isRewrite(segments))
        #expect(!WordDiff.isRewrite(WordDiff.segments(from: "Same text.", to: "Same text.")))
    }

    @Test func aTranslationAndAWrittenTextAreRewrites() {
        let translation = WordDiff.segments(
            from: "Das Meeting verschiebt sich auf Montag um zehn Uhr.",
            to: "The meeting is moving to Monday at ten o'clock.")
        #expect(WordDiff.isRewrite(translation))
        let written = WordDiff.segments(
            from: "Schreib Anna, dass ich später komme.",
            to: "Hallo Anna, ich schaffe es morgen leider erst gegen elf Uhr. Viele Grüße")
        #expect(WordDiff.isRewrite(written))
        #expect(!WordDiff.isRewrite([]))
    }

    @Test func theTwoTextsCanBeShownNextToEachOtherWithTheirOwnChanges() {
        let segments = WordDiff.segments(from: "um hello world", to: "Hello, world.")
        #expect(String(ChangesText.before(segments).characters) == "um hello world")
        #expect(String(ChangesText.after(segments).characters) == "Hello, world.")
        // What was taken out is struck through on the left and absent on the right.
        #expect(ChangesText.before(segments).runs.contains { $0.strikethroughStyle != nil })
        #expect(!ChangesText.after(segments).runs.contains { $0.strikethroughStyle != nil })
    }
}
