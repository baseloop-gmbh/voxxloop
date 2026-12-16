/// What a kept recording gave when it was transcribed and cleaned up again.
struct ReprocessedDictation: Equatable, Sendable {
    var text: String
    /// What was said; the same as `text` when cleanup did not run or changed nothing.
    var transcript: String
    var modeID: String
    var modeName: String
    var cleanupModel: String?
    /// The `SpeechModel` ID it was transcribed with this time.
    var speechModel: String
    var language: String?
    /// Why the text is as it was said although the mode asks for cleanup.
    var notice: String?
}
