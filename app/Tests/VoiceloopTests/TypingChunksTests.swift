import Testing

@testable import Voiceloop

struct TypingChunksTests {
    @Test func splitsIntoPiecesOfAtMostTheLimit() {
        let text = String(repeating: "abcde", count: 9)  // 45 characters
        let chunks = TypingChunks.split(text)
        #expect(chunks.map(\.count) == [20, 20, 5])
        #expect(chunks.joined() == text)
    }

    @Test func keepsCharactersWhole() {
        // Each flag is four UTF-16 units; splitting one would type garbage.
        let text = String(repeating: "🇩🇪", count: 6)
        let chunks = TypingChunks.split(text)
        #expect(chunks.allSatisfy { $0.utf16.count <= TypingChunks.maxLength })
        #expect(chunks.joined() == text)
    }

    @Test func lineBreaksAndTabsBecomeSpaces() {
        #expect(TypingChunks.split("one\ntwo\r\nthree\tfour") == ["one two three four"])
    }

    @Test func emptyTextHasNoChunks() {
        #expect(TypingChunks.split("").isEmpty)
    }
}
