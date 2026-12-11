/// Decides which mode a dictation uses, from the app it is going into.
@MainActor
protocol ModeResolver {
    /// The mode for the frontmost app, read when recording starts. Uses up a mode chosen
    /// in the menu for the next dictation.
    func currentMode() -> Mode
    /// The frontmost app's own mode, leaving a mode chosen in the menu in place.
    func automaticMode() -> Mode
}
