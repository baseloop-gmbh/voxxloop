/// Decides which mode a dictation uses, from the app it is going into.
@MainActor
protocol ModeResolver {
    /// The mode for the frontmost app, read when recording starts.
    func currentMode() -> Mode
}
