import Foundation

enum TextInserterError: Error, Equatable, LocalizedError {
    /// The text was left on the clipboard instead.
    case accessibilityNotGranted
    /// The user chose the apps voxxloop may control, and this one, named here, is not
    /// among them. The text was left on the clipboard instead.
    case appNotAllowed(String)
    /// A password field or another app has secure input on. The text was left on the
    /// clipboard instead.
    case secureInput
    /// Nothing had keyboard focus. The text was left on the clipboard instead.
    case noFocusedField
    case pasteFailed
    case typingFailed

    var errorDescription: String? {
        switch self {
        case .accessibilityNotGranted:
            String(
                localized:
                    "voxxloop may not insert text yet, so the text is on the clipboard instead. Allow it in Settings > General."
            )
        case .appNotAllowed(let app):
            String(localized: "voxxloop may not control \(app), so the text is on the clipboard instead.")
        case .secureInput:
            String(localized: "Secure input is on, so the text is on the clipboard instead.")
        case .noFocusedField:
            String(localized: "No text field has focus, so the text is on the clipboard instead.")
        case .pasteFailed, .typingFailed:
            String(localized: "The text could not be inserted.")
        }
    }
}
