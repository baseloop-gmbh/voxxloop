/// How a kept recording was made, stored with its history entry. What is not known, such
/// as after a crash, is `nil`.
struct RecordingDetails: Codable, Equatable, Sendable {
    /// In seconds.
    var duration: Double
    /// The `SpeechModel` ID it was last transcribed with.
    var speechModel: String?
    /// The code of the language that was set, or else of the one the speech model heard.
    var language: String?
    /// The name of the microphone.
    var microphone: String?
}
