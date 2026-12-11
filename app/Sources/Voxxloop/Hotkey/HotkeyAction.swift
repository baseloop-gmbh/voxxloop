/// What a press or release of the dictation key asks the controller to do.
enum HotkeyAction: Equatable, Sendable {
    case start
    /// Start a dictation whose transcript is an instruction to write a text.
    case startWriting
    /// Insert the last dictated text again.
    case insertLast
    case stop
    /// The key was used as a modifier (Fn+arrow), not for dictation: drop the recording
    /// it started without a trace.
    case discard
}
