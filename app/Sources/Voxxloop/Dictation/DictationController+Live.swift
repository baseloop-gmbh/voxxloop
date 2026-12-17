import Foundation

extension DictationController {
    /// The controller with the real microphone, speech model, cleanup and insertion.
    static func live(
        polisher: any Polisher,
        modeResolver: any ModeResolver,
        recordings: any RecordingKeeper,
        settings: @escaping @MainActor () -> DictationSettings
    ) -> DictationController {
        DictationController(
            recorder: AVAudioEngineRecorder(maxDuration: maxRecordingDuration),
            transcriber: WhisperKitTranscriber(storageDirectory: SpeechModel.storageDirectory),
            inserter: SystemTextInserter(),
            modeResolver: modeResolver,
            polisher: polisher,
            contextCapture: SystemContextCapture(),
            targetReader: SystemDictationTargetReader(),
            recordings: recordings,
            settings: settings
        )
    }
}
