/// Cleans up a transcript with a language model: fillers out, punctuation fixed, the
/// wording kept. With context in a mode that allows it, carries out what the transcript
/// asks about the context, such as writing a reply.
protocol Polisher: Sendable {
    /// Whether cleanup can run for a dictation in `mode`. Read when a dictation starts
    /// and finishes.
    /// - Parameter writing: Ask instead whether a text can be written in `mode`, from
    ///   an instruction or from context.
    @MainActor func availability(in mode: Mode, writing: Bool) -> PolisherAvailability

    /// Whether what is selected or copied goes along with a dictation in `mode`. A
    /// backend on this Mac gets none, so it is not even read.
    @MainActor func usesContext(in mode: Mode) -> Bool

    /// Called when a recording in `mode` starts, to get ready while the user speaks.
    func prepare(for mode: Mode) async

    func polish(_ request: PolishRequest) async throws -> PolishResult
}
