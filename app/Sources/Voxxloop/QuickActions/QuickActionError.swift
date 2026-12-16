import Foundation

/// Why a quick action did not run or gave no result. The text in the app is unchanged
/// in every case.
enum QuickActionError: Error, Equatable, LocalizedError {
    /// Cleanup is switched off in the settings, and quick actions with it.
    case needsClaude
    /// Cleanup is set to Apple's model, which does not run quick actions.
    case needsAPIBackend
    /// "Local only" is on and the cleanup model for this Mac is not the one chosen.
    case blockedByLocalOnly
    case noAPIKey
    /// The cleanup model for this Mac is chosen and not downloaded.
    case modelNotDownloaded
    case modelDownloading
    case selectionTooLong
    /// More than the model on this Mac is given at once.
    case selectionTooLongForThisMac
    case invalidAPIKey
    case modelNotFound
    case rateLimited
    case overloaded
    case network
    case timedOut
    /// Refused, cut off at the token limit, empty, or not understood.
    case unusableResponse
    case undoFailed
    /// voxxloop may not control the app with the selection, so it cannot read it.
    case noAccess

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
        case .textTooLong: self = .selectionTooLongForThisMac
        case .unusableResponse, .modelUnavailable, nil: self = .unusableResponse
        }
    }

    var errorDescription: String? {
        switch self {
        case .needsClaude:
            String(localized: "Quick actions need cleanup. Turn it on in Settings > Cleanup.")
        case .needsAPIBackend:
            String(localized: "Apple's model does not run quick actions. Choose another cleanup in Settings > Cleanup.")
        case .blockedByLocalOnly:
            String(
                localized:
                    "With “Local only” on, quick actions need the cleanup model on this Mac. Choose it in Settings > Cleanup."
            )
        case .noAPIKey:
            String(localized: "Add an Anthropic API key in Settings to use quick actions.")
        case .modelNotDownloaded:
            String(localized: "The cleanup model is not downloaded yet. Download it in Settings > Cleanup.")
        case .modelDownloading:
            String(localized: "The cleanup model is still downloading. Try again when it is there.")
        case .selectionTooLongForThisMac:
            String(
                localized:
                    "The selection is too long for the model on this Mac. Select up to \(MLXPolisher.maximumSelection) characters."
            )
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
            String(localized: "No usable result came back. Your text is unchanged.")
        case .undoFailed:
            String(localized: "The change could not be taken back. Press ⌘Z in the app.")
        case .noAccess:
            String(localized: "voxxloop may not read text in this app. Allow it in Settings > General.")
        }
    }
}
