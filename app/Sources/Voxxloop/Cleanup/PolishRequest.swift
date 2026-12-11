/// Everything Claude gets for one dictation.
struct PolishRequest: Equatable, Sendable {
    var transcript: String
    var mode: Mode
    var vocabulary: [String] = []
    var context: CapturedContext = .empty

    /// The transcript may be an instruction about the context, such as "answer this",
    /// and is carried out (SPEC section 5). Otherwise it is only cleaned up.
    var isWriting: Bool {
        mode.contextUse == .instruction && !context.isEmpty
    }
}
