/// What the overlay shows for a dictation state.
enum OverlayPhase: Equatable, Sendable {
    /// Recording: a blue glow that pulses with the voice.
    case listening
    /// Transcribing or inserting: a calm, paler glow with a slow shimmer.
    case processing
    /// A short red flash after a failure, then hidden.
    case failed
    case hidden

    init(_ state: DictationState) {
        switch state {
        case .recording: self = .listening
        case .transcribing, .polishing, .writing, .inserting: self = .processing
        case .failed: self = .failed
        case .idle, .cancelled: self = .hidden
        }
    }
}
