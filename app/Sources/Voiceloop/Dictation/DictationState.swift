/// The states of one dictation. `cancelled` and `failed` end a dictation like `idle`
/// does: the next toggle starts a new one.
enum DictationState: Equatable, Sendable {
    case idle
    case recording
    case transcribing
    case inserting
    case cancelled
    /// A short, user-facing sentence.
    case failed(String)

    /// Whether a new dictation can start from this state.
    var isFinished: Bool {
        switch self {
        case .idle, .cancelled, .failed: true
        case .recording, .transcribing, .inserting: false
        }
    }
}
