/// Everything Claude gets for one dictation.
struct PolishRequest: Equatable, Sendable {
    var transcript: String
    var mode: Mode
    var vocabulary: [String] = []
    var context: CapturedContext = .empty
    /// Started with the write shortcut: the transcript is an instruction to write a
    /// text, with or without context (SPEC section 5, Writing from an instruction).
    var fromInstruction = false

    /// The transcript may be an instruction, such as "answer this", and is carried out
    /// (SPEC section 5). Otherwise it is only cleaned up.
    var isWriting: Bool {
        fromInstruction || (mode.contextUse == .instruction && !context.isEmpty)
    }
}
