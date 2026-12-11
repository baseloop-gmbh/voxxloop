import AVFoundation
import Foundation

/// Microphone access, asked for in the first-launch guide.
enum MicrophonePermission {
    static var isGranted: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
    }

    /// True once the user has answered the system prompt either way.
    static var hasBeenAsked: Bool {
        AVCaptureDevice.authorizationStatus(for: .audio) != .notDetermined
    }

    /// Shows the system prompt the first time; later it only reports the answer.
    static func request() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .audio)
    }

    static let settingsURL = URL(
        string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")
}
