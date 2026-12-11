import Foundation

enum TextInserterError: Error, Equatable, LocalizedError {
    /// The text was left on the clipboard instead.
    case accessibilityNotGranted
    case pasteFailed

    var errorDescription: String? {
        switch self {
        case .accessibilityNotGranted:
            String(localized: "Accessibility access is off, so the text is on the clipboard instead.")
        case .pasteFailed:
            String(localized: "The text could not be inserted.")
        }
    }
}
