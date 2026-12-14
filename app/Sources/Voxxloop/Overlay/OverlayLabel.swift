/// The short text shown above the glow: the mode, if it is not the default one, and the
/// attached context; or a notice about what went wrong or was left out.
enum OverlayLabel {
    /// - Parameter writing: The dictation was started with the write shortcut.
    /// - Parameter offersActions: There are quick actions, which can be run on selected
    ///   text by saying their name.
    static func text(
        for state: DictationState, mode: Mode?, notice: String? = nil, context: CapturedContext? = nil,
        writing: Bool = false, offersActions: Bool = false
    ) -> String? {
        switch state {
        case .recording, .transcribing, .polishing, .inserting:
            var parts: [String] = []
            if writing {
                parts.append(String(localized: "Write"))
            }
            if let mode, mode.id != Mode.standard.id {
                parts.append(mode.name)
            }
            if let context, !context.isEmpty {
                parts.append(contextText(context))
            }
            if offersActions, state == .recording, !writing, context?.selection != nil {
                parts.append(String(localized: "Say an action"))
            }
            return parts.isEmpty ? nil : parts.joined(separator: " · ")
        case .writing:
            return String(localized: "Writing…")
        case .failed(let message):
            return message
        case .cancelled:
            return String(localized: "Cancelled")
        case .idle:
            return notice
        }
    }

    /// "Context: 1,234 characters", and whether it had to be shortened.
    static func contextText(_ context: CapturedContext) -> String {
        let count = context.characterCount.formatted()
        return context.wasShortened
            ? String(localized: "Context: \(count) characters, shortened")
            : String(localized: "Context: \(count) characters")
    }
}
