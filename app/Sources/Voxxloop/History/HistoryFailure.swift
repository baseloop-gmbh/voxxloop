import Foundation

/// Why a kept dictation has no text, or not the one that was asked for.
enum HistoryFailure: String, Codable, Equatable, Sendable {
    case notTranscribed
    case nothingRecognized
    /// Claude could not carry out the instruction; the entry holds what was said.
    case notWritten
    /// The app ended before the dictation did. Found by its recording at the next start.
    case interrupted

    var description: String {
        switch self {
        case .notTranscribed: String(localized: "The recording could not be transcribed.")
        case .nothingRecognized: String(localized: "No speech was recognized.")
        case .notWritten: String(localized: "Claude could not write the text.")
        case .interrupted: String(localized: "voxxloop quit before this was transcribed.")
        }
    }
}
