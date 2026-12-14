import Foundation

/// A language a text can be translated into or written in, by its code. Used by
/// translation actions and by a mode's output language.
struct TextLanguage: Equatable, Hashable, Sendable, Identifiable {
    let code: String

    var id: String { code }

    /// The languages offered in the settings.
    static let all: [TextLanguage] = [
        "de", "en", "fr", "es", "it", "pt", "nl", "pl", "cs", "da", "sv", "nb", "fi", "hu", "ro", "el", "tr", "uk",
        "ru", "ar", "he", "hi", "zh", "ja", "ko",
    ].map(TextLanguage.init(code:))

    /// The language's own name for itself, as shown to the user: "Deutsch", "English".
    var name: String {
        let own = Locale(identifier: code).localizedString(forLanguageCode: code) ?? code
        return own.prefix(1).uppercased(with: Locale(identifier: code)) + own.dropFirst()
    }

    /// The English name, for the prompt: "German".
    var englishName: String {
        Locale(identifier: "en").localizedString(forLanguageCode: code) ?? code
    }

    static func name(for code: String) -> String {
        TextLanguage(code: code).name
    }
}
