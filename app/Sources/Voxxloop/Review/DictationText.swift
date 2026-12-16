/// One version of a dictation with its text. Undo and Redo go through them in the order
/// they were made.
struct DictationText: Equatable, Sendable {
    var version: DictationVersion
    var text: String
    /// The model the text came from, as the history names it; `nil` for what was said.
    var model: String?
}

extension DictationText {
    /// What there is right after a dictation: what was said and, if cleanup changed it,
    /// the cleaned-up text, which is in the app. Nothing for a text Claude wrote from what
    /// was said: there the transcript is an instruction, not a version.
    static func versions(of dictation: InsertedDictation) -> [DictationText] {
        guard dictation.isCleanup else { return [] }
        let spoken = DictationText(version: .spoken, text: dictation.transcript)
        guard dictation.wasCleanedUp else { return [spoken] }
        return [spoken, DictationText(version: .cleaned, text: dictation.text, model: dictation.cleanupModel)]
    }
}
