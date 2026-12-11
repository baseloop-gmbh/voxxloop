/// Reads what the user had selected or copied, at the moment recording starts.
@MainActor
protocol ContextCapture {
    func capture(_ options: ContextOptions) async -> CapturedContext
}
