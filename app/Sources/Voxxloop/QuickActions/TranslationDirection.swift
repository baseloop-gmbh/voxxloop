/// From which language into which a translation action translates.
struct TranslationDirection: Equatable, Sendable {
    /// The language of the selected text, if it could be told.
    var source: String?
    /// `nil` when the source is unknown and Claude picks the other of the two languages.
    var target: String?
    /// The languages of the action, as set by the user.
    var languages: [String]

    /// - Parameter detect: Says which of the given languages a text is in, or `nil`.
    static func make(
        for languages: [String], text: String, detect: (String, [String]) -> String?
    ) -> TranslationDirection? {
        guard let first = languages.first else { return nil }
        guard languages.count > 1 else {
            return TranslationDirection(source: nil, target: first, languages: [first])
        }
        let pair = Array(languages.prefix(2))
        guard let source = detect(text, pair), pair.contains(source) else {
            return TranslationDirection(source: nil, target: nil, languages: pair)
        }
        return TranslationDirection(source: source, target: pair.first { $0 != source }, languages: pair)
    }

    /// "Deutsch → English" as shown in the overlay; "Deutsch ⇄ English" while the
    /// direction is not known.
    var label: String {
        if let source, let target {
            return "\(TextLanguage.name(for: source)) → \(TextLanguage.name(for: target))"
        }
        if let target {
            return "→ \(TextLanguage.name(for: target))"
        }
        return languages.map(TextLanguage.name(for:)).joined(separator: " ⇄ ")
    }
}
