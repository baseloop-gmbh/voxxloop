import Foundation

extension PolisherAvailability {
    /// One sentence for the overlay about a dictation that was inserted as it was said.
    /// `nil` where there is nothing to explain.
    var notice: String? {
        switch self {
        case .disabled, .ready, .needsAPIBackend:
            nil
        case .noAPIKey:
            PolisherError.noAPIKey.errorDescription
        case .modelNotDownloaded:
            String(localized: "The cleanup model is not downloaded yet. The text is unedited.")
        case .downloading:
            String(localized: "The cleanup model is still downloading. The text is unedited.")
        case .appleIntelligenceUnavailable(.deviceNotEligible):
            String(localized: "This Mac does not support Apple Intelligence. The text is unedited.")
        case .appleIntelligenceUnavailable(.notEnabled):
            String(localized: "Apple Intelligence is switched off. The text is unedited.")
        case .appleIntelligenceUnavailable(.modelNotReady):
            String(localized: "Apple's model is not ready yet. The text is unedited.")
        case .appleIntelligenceUnavailable(.needsNewerSystem):
            String(localized: "Cleanup with Apple's model needs macOS 26 or later. The text is unedited.")
        case .blockedByLocalOnly:
            String(localized: "“Local only” is on and no cleanup on this Mac is chosen. The text is unedited.")
        }
    }
}
