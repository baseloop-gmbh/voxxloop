/// A dictation that reached the user, for the history and for taking cleanup back: the
/// text that was inserted or left on the clipboard, what was said, and the mode it ran in.
struct InsertedDictation: Equatable, Sendable {
    var text: String
    /// The transcript before cleanup; the same as `text` when cleanup did not run.
    var transcript: String
    var modeID: String?
    var modeName: String?
    /// How the text reached the app. `nil` when it was left on the clipboard.
    var insertion: TextInsertion?
    /// How the mode inserts text, to put another version in the same way.
    var method: InsertionMethod
    /// Whether `text` is what was said, cleaned up. `false` for a text Claude wrote from
    /// what was said, such as a reply: there the transcript is an instruction.
    var isCleanup: Bool

    init(
        text: String, transcript: String? = nil, modeID: String? = nil, modeName: String? = nil,
        insertion: TextInsertion? = nil, method: InsertionMethod = .paste, isCleanup: Bool = true
    ) {
        self.text = text
        self.transcript = transcript ?? text
        self.modeID = modeID
        self.modeName = modeName
        self.insertion = insertion
        self.method = method
        self.isCleanup = isCleanup
    }

    /// Whether cleanup changed what was said.
    var wasCleanedUp: Bool { isCleanup && text != transcript }
}
