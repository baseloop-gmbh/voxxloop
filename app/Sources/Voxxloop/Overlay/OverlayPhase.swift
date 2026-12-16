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

    /// A quick action glows while Claude works and while the result is inserted. The
    /// capsule and the cards say the rest; a spoken correction glows as a dictation.
    init(_ state: QuickActionState) {
        switch state {
        case .running, .inserting: self = .processing
        case .failed: self = .failed
        case .idle, .choosing, .preview, .listening, .done, .undone, .notice: self = .hidden
        }
    }

    /// A dictation glows again while Claude corrects it. The rest is up to its capsule.
    init(_ state: DictationReviewState) {
        self = state == .correcting ? .processing : .hidden
    }
}
