import Foundation

extension TranscriberStatus {
    /// One short, user-facing line, shared by the menu and the settings window.
    var localizedDescription: String {
        switch self {
        case .notPrepared, .loading:
            return String(localized: "Preparing the speech model…")
        case .downloading(let fraction):
            let percent = fraction.formatted(.percent.precision(.fractionLength(0)))
            return String(localized: "Downloading the speech model… \(percent)")
        case .ready:
            return String(localized: "Ready")
        case .failed(let message):
            return message
        }
    }
}
