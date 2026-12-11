/// The short text shown above the glow: the mode, if it is not the default one, or a
/// notice that says why nothing was inserted.
enum OverlayLabel {
    static func text(for state: DictationState, mode: Mode?) -> String? {
        switch state {
        case .recording, .transcribing, .inserting:
            guard let mode, mode.id != Mode.standard.id else { return nil }
            return mode.name
        case .failed(let message):
            return message
        case .cancelled:
            return String(localized: "Cancelled")
        case .idle:
            return nil
        }
    }
}
