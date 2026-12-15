/// What the speech model made of a recording.
struct Transcription: Equatable, Sendable {
    var text: String
    /// The codes of the languages it recognised, in the order they were spoken; empty
    /// if the engine does not tell.
    var languages: [String] = []
}
