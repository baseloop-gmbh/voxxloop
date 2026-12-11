/// A spoken language the app supports. `nil` where a `Language?` is expected means
/// the speech model detects the language itself.
enum Language: String, CaseIterable, Sendable {
    case english = "en"
    case german = "de"
}
