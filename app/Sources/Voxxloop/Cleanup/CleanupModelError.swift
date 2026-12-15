import Foundation

/// Why the cleanup model could not be downloaded.
enum CleanupModelError: Error, Equatable, LocalizedError {
    /// The conversion is not published yet, so there is nothing to download.
    case notPublished
    case downloadFailed
    /// A downloaded file is not the one the app expects.
    case verificationFailed
    case storageFailed

    var errorDescription: String? {
        switch self {
        case .notPublished:
            String(localized: "The cleanup model is not available for download yet.")
        case .downloadFailed:
            String(localized: "The cleanup model could not be downloaded. Check the internet connection.")
        case .verificationFailed:
            String(localized: "The downloaded cleanup model is not the expected one and was deleted.")
        case .storageFailed:
            String(localized: "The cleanup model could not be saved. Check the free disk space.")
        }
    }
}
