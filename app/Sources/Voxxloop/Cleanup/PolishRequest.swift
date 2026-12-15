/// Everything a cleanup backend gets for one dictation.
struct PolishRequest: Equatable, Sendable {
    var transcript: String
    var mode: Mode
    var vocabulary: [String] = []
    var context: CapturedContext = .empty
    /// Started with the write shortcut: the transcript is an instruction to write a
    /// text, with or without context (SPEC section 5, Writing from an instruction).
    var fromInstruction = false
    /// The languages the speech model recognised in what was said; empty if it does not
    /// tell. For a backend on this Mac, which is told the language (SPEC section 5).
    var spokenLanguages: [String] = []
    /// The languages that may have been spoken: the one set in General, or every
    /// language the app supports.
    var possibleLanguages: [String] = Language.allCases.map(\.rawValue)

    /// The transcript may be an instruction, such as "answer this", and is carried out
    /// (SPEC section 5). Otherwise it is only cleaned up.
    var isWriting: Bool {
        fromInstruction || (mode.contextUse == .instruction && !context.isEmpty)
    }
}
