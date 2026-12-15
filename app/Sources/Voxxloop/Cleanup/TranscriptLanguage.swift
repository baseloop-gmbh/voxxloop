/// The language of a transcript, as a small model is told it (SPEC section 5, Prompt
/// for small models). Told nothing, such a model answers a German dictation in English
/// now and then.
enum TranscriptLanguage: Equatable, Sendable {
    /// One language, by its code.
    case one(String)
    /// Several languages in one dictation.
    case mixed([String])

    /// Below this the recogniser is taken to have seen a mix.
    static let minimumConfidence = 0.8
    /// Shorter transcripts say too little about their language to state one.
    static let minimumLength = 25

    /// - Parameter spoken: What the speech model recognised; it knows best, because it
    ///   wrote the transcript in that language.
    /// - Parameter possible: The languages that may have been spoken, for the
    ///   recogniser on this Mac when the speech model does not tell.
    static func of(_ transcript: String, spoken: [String], possible: [String]) -> TranscriptLanguage? {
        let spoken = distinct(spoken)
        if spoken.count == 1 { return .one(spoken[0]) }
        if spoken.count > 1 { return .mixed(spoken.sorted()) }

        let possible = distinct(possible)
        if possible.count == 1 { return .one(possible[0]) }
        guard transcript.count >= minimumLength,
            let best = LanguageDetector.mostLikely(of: transcript, among: possible)
        else { return nil }
        return best.confidence >= minimumConfidence ? .one(best.code) : .mixed(possible.sorted())
    }

    private static func distinct(_ codes: [String]) -> [String] {
        var seen = Set<String>()
        return codes.filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// The sentence for the prompt.
    var promptLine: String {
        switch self {
        case .one(let code):
            let name = TextLanguage(code: code).englishName
            return "The transcript is in \(name). The cleaned text must be in \(name)."
        case .mixed(let codes):
            let names = codes.map { TextLanguage(code: $0).englishName }
            return
                "The transcript mixes \(names.joined(separator: " and ")). Keep every part in the language it was spoken in."
        }
    }
}
