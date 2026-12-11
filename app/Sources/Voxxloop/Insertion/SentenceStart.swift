import NaturalLanguage

/// Lowercases the first word of dictated text that continues a sentence: Whisper and
/// Claude start every transcript with a capital, which is wrong in "Wir sehen uns |"
/// followed by "Aber nur kurz." Only words that are surely not capitalised anyway are
/// changed: nouns, names and unknown words keep their capital.
enum SentenceStart {
    /// The end of a sentence: after these the capital stays.
    private static let enders: Set<Character> = [".", "!", "?", "…", ":"]
    /// Capitalised in the middle of a sentence too: English "I", and the German formal
    /// address, where "sie" would mean someone else.
    private static let alwaysCapital: Set<String> = [
        "I", "Sie", "Ihnen", "Ihr", "Ihre", "Ihren", "Ihrem", "Ihrer", "Ihres",
    ]
    /// Word classes that are lowercase within a sentence in German and English.
    private static let lowercaseClasses: Set<NLTag> = [
        .pronoun, .determiner, .conjunction, .adverb, .verb, .adjective, .preposition, .particle, .interjection,
    ]

    static func adjust(_ text: String, after context: CursorContext) -> String {
        guard continuesSentence(after: context) else { return text }
        let word = text.prefix { $0.isLetter }
        guard let first = word.first, first.isUppercase,
            word.dropFirst().allSatisfy(\.isLowercase),
            !alwaysCapital.contains(String(word)),
            isLowercaseWithinSentence(text)
        else { return text }
        return first.lowercased() + text.dropFirst()
    }

    /// Whether the text before the cursor stops in the middle of a sentence: on the same
    /// line, after a letter, a digit, a comma or a semicolon.
    static func continuesSentence(after context: CursorContext) -> Bool {
        guard case .after(let before) = context else { return false }
        let trailing = before.reversed().prefix { $0.isWhitespace }
        guard !trailing.contains(where: \.isNewline),
            let last = before.last(where: { !$0.isWhitespace })
        else { return false }
        return !enders.contains(last) && (last.isLetter || last.isNumber || last == "," || last == ";")
    }

    private static func isLowercaseWithinSentence(_ text: String) -> Bool {
        // Short texts are often taken for another language; voxxloop speaks German and English.
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.german, .english]
        recognizer.processString(text)

        let tagger = NLTagger(tagSchemes: [.lexicalClass, .nameType])
        tagger.string = text
        tagger.setLanguage(recognizer.dominantLanguage ?? .english, range: text.startIndex..<text.endIndex)
        let wordClass = tagger.tag(at: text.startIndex, unit: .word, scheme: .lexicalClass).0
        let name = tagger.tag(at: text.startIndex, unit: .word, scheme: .nameType).0
        guard let wordClass, lowercaseClasses.contains(wordClass) else { return false }
        return name == nil || name == .otherWord
    }
}
