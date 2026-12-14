import NaturalLanguage

/// Tells which of a few languages a text is written in, on this Mac.
enum LanguageDetector {
    /// Below this the recogniser guesses.
    static let minimumConfidence = 0.6

    static func language(of text: String, among codes: [String]) -> String? {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = codes.map { NLLanguage(rawValue: $0) }
        // The start of a long text says enough.
        recognizer.processString(String(text.prefix(2_000)))
        guard let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first,
            confidence >= minimumConfidence
        else { return nil }
        return language.rawValue
    }
}
