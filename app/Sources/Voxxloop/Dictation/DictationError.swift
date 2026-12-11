import Foundation

/// Errors of the dictation flow itself, as opposed to errors of a pipeline unit.
enum DictationError: Error, Equatable, LocalizedError {
    case modelNotReady
    case nothingRecognized

    var errorDescription: String? {
        switch self {
        case .modelNotReady:
            String(localized: "The speech model is not ready yet.")
        case .nothingRecognized:
            String(localized: "No speech was recognized.")
        }
    }
}
