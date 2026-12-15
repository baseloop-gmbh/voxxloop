import Foundation

/// Why a quick action did not run or gave no result. The text in the app is unchanged
/// in every case.
enum QuickActionError: Error, Equatable, LocalizedError {
    /// Claude is switched off in the settings.
    case needsClaude
    /// Cleanup is set to run on this Mac, where quick actions do not run.
    case needsAPIBackend
    /// "Local only" is on.
    case blockedByLocalOnly
    case noAPIKey
    case selectionTooLong
    case invalidAPIKey
    case modelNotFound
    case rateLimited
    case overloaded
    case network
    case timedOut
    /// Refused, cut off at the token limit, empty, or not understood.
    case unusableResponse
    case undoFailed

    /// What went wrong in the request, from the error the rewriter threw.
    init(_ error: any Error) {
        if error is Deadline.Exceeded || error is CancellationError {
            self = .timedOut
            return
        }
        switch error as? PolisherError {
        case .noAPIKey: self = .noAPIKey
        case .invalidAPIKey: self = .invalidAPIKey
        case .modelNotFound: self = .modelNotFound
        case .rateLimited: self = .rateLimited
        case .overloaded: self = .overloaded
        case .network: self = .network
        case .timedOut: self = .timedOut
        case .blockedByLocalOnly: self = .blockedByLocalOnly
        case .unusableResponse, .modelUnavailable, nil: self = .unusableResponse
        }
    }

    var errorDescription: String? {
        switch self {
        case .needsClaude:
            String(localized: "Quick actions need Claude. Turn it on in Settings > Cleanup.")
        case .needsAPIBackend:
            String(localized: "Quick actions need Claude. Cleanup is set to run on this Mac.")
        case .blockedByLocalOnly:
            String(localized: "Quick actions are off while “Local only” is on.")
        case .noAPIKey:
            String(localized: "Add an Anthropic API key in Settings to use quick actions.")
        case .selectionTooLong:
            String(localized: "The selection is too long for a quick action. Select less text.")
        case .invalidAPIKey:
            String(localized: "Claude rejected the API key. Your text is unchanged.")
        case .modelNotFound:
            String(localized: "The model was not found. Check it in Settings. Your text is unchanged.")
        case .rateLimited:
            String(localized: "Claude is limiting requests right now. Your text is unchanged.")
        case .overloaded:
            String(localized: "Claude is busy right now. Your text is unchanged.")
        case .network:
            String(localized: "No connection to Claude. Your text is unchanged.")
        case .timedOut:
            String(localized: "That took too long. Your text is unchanged.")
        case .unusableResponse:
            String(localized: "Claude gave no usable result. Your text is unchanged.")
        case .undoFailed:
            String(localized: "The change could not be taken back. Press ⌘Z in the app.")
        }
    }
}
