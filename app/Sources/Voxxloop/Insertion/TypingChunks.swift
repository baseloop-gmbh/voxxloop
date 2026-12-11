/// Splits text into the pieces sent as synthetic key events.
enum TypingChunks {
    /// A keyboard event carries at most this many UTF-16 units of text.
    static let maxLength = 20

    /// Splits at character boundaries, so emoji and accented letters stay whole.
    /// Line breaks and tabs become spaces (`SingleLine`).
    static func split(_ text: String, maxLength: Int = maxLength) -> [String] {
        var chunks: [String] = []
        var current = ""
        var currentLength = 0
        for character in SingleLine.make(text) {
            let length = character.utf16.count
            if currentLength + length > maxLength, !current.isEmpty {
                chunks.append(current)
                current = ""
                currentLength = 0
            }
            current.append(character)
            currentLength += length
        }
        if !current.isEmpty {
            chunks.append(current)
        }
        return chunks
    }
}
