/// The short text shown above the glow: the mode, if it is not the default one, or a
/// notice about what went wrong or was left out.
enum OverlayLabel {
    static func text(for state: DictationState, mode: Mode?, notice: String? = nil) -> String? {
        switch state {
        case .recording, .transcribing, .polishing, .inserting:
            guard let mode, mode.id != Mode.standard.id else { return nil }
            return mode.name
        case .failed(let message):
            return message
        case .cancelled:
            return String(localized: "Cancelled")
        case .idle:
            return notice
        }
    }
}
