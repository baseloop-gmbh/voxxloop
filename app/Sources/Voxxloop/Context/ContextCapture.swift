/// Reads what the user had selected or copied, at the moment recording starts.
@MainActor
protocol ContextCapture {
    func capture(_ options: ContextOptions) async -> CapturedContext
    /// Whether `selection` is still selected in the frontmost app, so that inserting
    /// would overwrite it. `true` when the app does not tell.
    func isStillSelected(_ selection: String) -> Bool
}
