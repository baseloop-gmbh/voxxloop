/// Keeps the audio of dictations while they run through the pipeline. What was inserted
/// reaches the history through `DictationController.onInserted`.
@MainActor
protocol RecordingKeeper: AnyObject {
    /// Whether the user wants audio to be kept.
    var isKeepingAudio: Bool { get }
    /// Saves the audio of a dictation that is about to be transcribed, if audio is kept.
    func save(_ audio: [Float], details: RecordingDetails) async -> RecordingSaveResult
    /// Deletes the audio of a dictation the user cancelled or that turned out to be the
    /// name of a quick action.
    func discard(_ recording: Recording)
    /// Keeps a dictation that did not make it into an app, so it can be tried again.
    func keep(_ dictation: UnfinishedDictation)
}
