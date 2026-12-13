import NaturalLanguage

/// Makes sure the word classes `SentenceStart` needs are on this Mac. macOS loads them
/// per language and only on request: without the German ones, German words in the
/// middle of a sentence keep their capital.
enum WordClassAssets {
    /// The languages voxxloop speaks.
    static let languages: [NLLanguage] = [.german, .english]

    static func isAvailable(for language: NLLanguage) -> Bool {
        NLTagger.availableTagSchemes(for: .word, language: language).contains(.lexicalClass)
    }

    /// Asks macOS for the word classes of every language that lacks them. macOS may load
    /// them later; `SentenceStart` uses them from the next dictation on.
    ///
    /// - Returns: The result for each language that was requested.
    @discardableResult
    static func requestMissing(
        isAvailable: (NLLanguage) -> Bool = isAvailable(for:),
        request: (NLLanguage) async throws -> NLTagger.AssetsResult = {
            try await NLTagger.requestAssets(for: $0, tagScheme: .lexicalClass)
        }
    ) async -> [NLLanguage: NLTagger.AssetsResult] {
        var results: [NLLanguage: NLTagger.AssetsResult] = [:]
        for language in languages where !isAvailable(language) {
            let result: NLTagger.AssetsResult
            do {
                result = try await request(language)
            } catch {
                result = .error
            }
            results[language] = result
            Log.insertion.notice(
                "Word classes for \(language.rawValue, privacy: .public) requested: \(describe(result), privacy: .public)"
            )
        }
        return results
    }

    private static func describe(_ result: NLTagger.AssetsResult) -> String {
        switch result {
        case .available: "available"
        case .notAvailable: "not available"
        case .error: "error"
        @unknown default: "unknown"
        }
    }
}
