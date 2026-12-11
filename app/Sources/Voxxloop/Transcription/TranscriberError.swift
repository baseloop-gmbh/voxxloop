import Foundation

enum TranscriberError: Error, Equatable, LocalizedError {
    case downloadFailed
    case loadFailed
    case notLoaded
    case transcriptionFailed

    var errorDescription: String? {
        switch self {
        case .downloadFailed:
            String(localized: "The speech model could not be downloaded. Check the internet connection.")
        case .loadFailed:
            String(localized: "The speech model could not be loaded.")
        case .notLoaded:
            String(localized: "The speech model is not ready yet.")
        case .transcriptionFailed:
            String(localized: "The recording could not be transcribed.")
        }
    }
}
