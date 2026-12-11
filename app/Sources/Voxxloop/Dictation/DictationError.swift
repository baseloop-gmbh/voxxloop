import Foundation

/// Errors of the dictation flow itself, as opposed to errors of a pipeline unit.
enum DictationError: Error, Equatable, LocalizedError {
    case modelNotReady
    case nothingRecognized
    /// Writing from context failed; what was said is on the clipboard.
    case writingFailed

    var errorDescription: String? {
        switch self {
        case .modelNotReady:
            String(localized: "The speech model is not ready yet.")
        case .nothingRecognized:
            String(localized: "No speech was recognized.")
        case .writingFailed:
            String(localized: "Claude could not write the text. What you said is on the clipboard.")
        }
    }
}
