import Foundation

extension DictationController {
    /// The controller with the real microphone, speech model, cleanup and insertion.
    static func live(
        polisher: any Polisher,
        modeResolver: any ModeResolver,
        settings: @escaping @MainActor () -> DictationSettings
    ) -> DictationController {
        let models = URL.applicationSupportDirectory
            .appending(path: "voxxloop", directoryHint: .isDirectory)
            .appending(path: "Models", directoryHint: .isDirectory)
        return DictationController(
            recorder: AVAudioEngineRecorder(maxDuration: maxRecordingDuration),
            transcriber: WhisperKitTranscriber(storageDirectory: models),
            inserter: SystemTextInserter(),
            modeResolver: modeResolver,
            polisher: polisher,
            contextCapture: SystemContextCapture(),
            settings: settings
        )
    }
}
