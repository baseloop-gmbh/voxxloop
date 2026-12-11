import Foundation

enum AudioRecorderError: Error, Equatable, LocalizedError {
    case microphoneAccessDenied
    case noInputDevice
    case engineFailed

    var errorDescription: String? {
        switch self {
        case .microphoneAccessDenied:
            String(localized: "Microphone access is off. Turn it on in System Settings > Privacy & Security.")
        case .noInputDevice:
            String(localized: "No microphone was found.")
        case .engineFailed:
            String(localized: "The microphone could not be started.")
        }
    }
}
