/// What a press or release of the dictation key asks the controller to do.
enum HotkeyAction: Equatable, Sendable {
    case start
    case stop
    /// The key was used as a modifier (Fn+arrow), not for dictation: drop the recording
    /// it started without a trace.
    case discard
}
