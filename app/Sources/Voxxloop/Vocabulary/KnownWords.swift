import AppKit

/// Tells whether a word is one the system's dictionaries know, in any of the languages
/// the app supports. A word the user taught the spell checker counts too.
@MainActor
enum KnownWords {
    static func contains(_ word: String) -> Bool {
        Language.allCases.contains { language in
            let misspelled = NSSpellChecker.shared.checkSpelling(
                of: word, startingAt: 0, language: language.rawValue, wrap: false, inSpellDocumentWithTag: 0,
                wordCount: nil)
            return misspelled.location == NSNotFound
        }
    }
}
