import Foundation

enum QuickActionFileError: Error, Equatable, LocalizedError {
    case notAnAction
    /// Written by a later version of the app.
    case newerVersion

    var errorDescription: String? {
        switch self {
        case .notAnAction:
            String(localized: "This file is not a voxxloop quick action.")
        case .newerVersion:
            String(localized: "This action was exported by a newer version of voxxloop.")
        }
    }
}
