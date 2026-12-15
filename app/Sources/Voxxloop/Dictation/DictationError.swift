import Foundation

/// Errors of the dictation flow itself, as opposed to errors of a pipeline unit.
enum DictationError: Error, Equatable, LocalizedError {
    case modelNotReady
    case nothingRecognized
    /// Writing from context failed; what was said is on the clipboard.
    case writingFailed
    /// Writing from an instruction was asked for, but Claude is off or has no key.
    case writingNeedsClaude
    /// Writing was asked for in a mode that is cleaned up on this Mac.
    case writingNeedsAPIBackend
    /// Writing was asked for while "local only" is on.
    case writingBlockedByLocalOnly

    var errorDescription: String? {
        switch self {
        case .modelNotReady:
            String(localized: "The speech model is not ready yet.")
        case .nothingRecognized:
            String(localized: "No speech was recognized.")
        case .writingFailed:
            String(localized: "Claude could not write the text. What you said is on the clipboard.")
        case .writingNeedsClaude:
            String(localized: "Writing needs Claude. Turn it on and add an API key in Settings > Cleanup.")
        case .writingNeedsAPIBackend:
            String(localized: "Writing needs Claude. This mode is cleaned up on this Mac.")
        case .writingBlockedByLocalOnly:
            String(localized: "Writing is off while “Local only” is on.")
        }
    }
}
