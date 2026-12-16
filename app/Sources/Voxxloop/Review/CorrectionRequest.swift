/// What a spoken correction of a dictation sends to Claude.
struct CorrectionRequest: Equatable, Sendable {
    /// The text that is in the app.
    var text: String
    /// What was said first, before cleanup.
    var transcript: String
    /// What the user said should be different.
    var correction: String
    /// The mode of the dictation, which may name its own writing model.
    var mode: Mode
    /// Terms to spell exactly as given.
    var vocabulary: [String] = []
}
