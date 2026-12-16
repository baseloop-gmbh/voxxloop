/// Records and transcribes what the user says, for a correction to the result of a quick
/// action or to a dictation. Nothing is cleaned up or inserted.
@MainActor
protocol SpokenInput {
    /// Starts recording. `receive` is called once, when the recording was stopped and
    /// transcribed, was cancelled or failed.
    func listen(_ receive: @escaping @MainActor (SpokenInputResult) async -> Void) async
    /// Stops the recording that `listen` started.
    func finishListening() async
    /// Ends the recording that `listen` started without transcribing it.
    func cancelListening() async
}
