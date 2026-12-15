import Foundation

/// Why cleanup failed. In every case the raw transcript is inserted instead.
enum PolisherError: Error, Equatable, LocalizedError {
    case noAPIKey
    case invalidAPIKey
    case modelNotFound
    case rateLimited
    case overloaded
    case network
    case timedOut
    /// Refused, cut off at the token limit, empty, or not understood.
    case unusableResponse
    /// The model on this Mac is missing or could not be loaded.
    case modelUnavailable
    /// The request would have gone to the API while "local only" is on. Nothing was sent.
    case blockedByLocalOnly
    /// More text than the model on this Mac is given at once.
    case textTooLong

    var errorDescription: String? {
        switch self {
        case .noAPIKey:
            String(localized: "Add an Anthropic API key in Settings to clean up dictated text.")
        case .invalidAPIKey:
            String(localized: "Claude rejected the API key. The text is unedited.")
        case .modelNotFound:
            String(localized: "The cleanup model was not found. Check it in Settings. The text is unedited.")
        case .rateLimited:
            String(localized: "Claude is limiting requests right now. The text is unedited.")
        case .overloaded:
            String(localized: "Claude is busy right now. The text is unedited.")
        case .network:
            String(localized: "No connection to Claude. The text is unedited.")
        case .timedOut:
            String(localized: "Cleanup took too long. The text is unedited.")
        case .unusableResponse:
            String(localized: "Cleanup failed. The text is unedited.")
        case .modelUnavailable:
            String(localized: "The cleanup model on this Mac could not be used. The text is unedited.")
        case .blockedByLocalOnly:
            String(localized: "“Local only” is on, so nothing was sent. The text is unedited.")
        case .textTooLong:
            String(localized: "The text is too long for the model on this Mac. The text is unedited.")
        }
    }
}
