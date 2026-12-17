/// What the user has set that changes a dictation, read when it starts.
struct DictationSettings: Equatable, Sendable {
    /// `nil` lets the speech model detect the language.
    var language: Language?
    var vocabulary = Vocabulary(hints: [], replacements: [])
    var context = ContextOptions.off
    /// The UID of the microphone to record from; `nil` for the system default.
    var microphone: String?
    /// The `SpeechModel` ID to transcribe with.
    var speechModel = SpeechModel.default.id
    /// Whether to read which app and window the dictation goes into, for the history.
    var readsTarget = false
}
