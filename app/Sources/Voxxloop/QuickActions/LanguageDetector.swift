import NaturalLanguage

/// Tells which of a few languages a text is written in, on this Mac.
enum LanguageDetector {
    /// Below this the recogniser guesses.
    static let minimumConfidence = 0.6

    static func language(of text: String, among codes: [String]) -> String? {
        guard let best = mostLikely(of: text, among: codes), best.confidence >= minimumConfidence else {
            return nil
        }
        return best.code
    }

    /// The most likely of `codes` and how sure the recogniser is of it, from 0 to 1.
    static func mostLikely(of text: String, among codes: [String]) -> (code: String, confidence: Double)? {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = codes.map { NLLanguage(rawValue: $0) }
        // The start of a long text says enough.
        recognizer.processString(String(text.prefix(2_000)))
        guard let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first else { return nil }
        return (language.rawValue, confidence)
    }
}
