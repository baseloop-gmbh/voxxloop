import Foundation

extension DictationController {
    /// The controller with the real microphone, speech model, cleanup and insertion.
    static func live(polisher: any Polisher) -> DictationController {
        let models = URL.applicationSupportDirectory
            .appending(path: "voiceloop", directoryHint: .isDirectory)
            .appending(path: "Models", directoryHint: .isDirectory)
        return DictationController(
            recorder: AVAudioEngineRecorder(maxDuration: maxRecordingDuration),
            transcriber: WhisperKitTranscriber(storageDirectory: models),
            inserter: SystemTextInserter(),
            modeResolver: FrontmostAppModeResolver(),
            polisher: polisher
        )
    }
}
