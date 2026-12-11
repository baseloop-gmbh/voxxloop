/// The states of one dictation. `cancelled` and `failed` end a dictation like `idle`
/// does: the next toggle starts a new one.
enum DictationState: Equatable, Sendable {
    case idle
    case recording
    case transcribing
    /// Claude is cleaning up the transcript.
    case polishing
    /// Claude carries out what was said about the selected text, such as writing a reply.
    case writing
    case inserting
    case cancelled
    /// A short, user-facing sentence.
    case failed(String)

    /// Whether a new dictation can start from this state.
    var isFinished: Bool {
        switch self {
        case .idle, .cancelled, .failed: true
        case .recording, .transcribing, .polishing, .writing, .inserting: false
        }
    }
}
