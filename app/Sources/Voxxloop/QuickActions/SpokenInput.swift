/// Records and transcribes what the user says, for a correction to the result of a quick
/// action. Nothing is cleaned up or inserted.
@MainActor
protocol SpokenInput {
    /// Starts recording. `receive` is called once, when the recording was stopped and
    /// transcribed, was cancelled or failed.
    func listen(_ receive: @escaping @MainActor (SpokenInputResult) async -> Void) async
    /// Stops the recording that `listen` started.
    func finishListening() async
}
