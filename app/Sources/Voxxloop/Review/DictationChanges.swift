/// Two versions of a dictation next to each other, for the changes card.
struct DictationChanges: Equatable, Sendable {
    /// Whether a spoken correction made the change, not cleanup.
    var isCorrection: Bool
    var before: String
    var after: String
    var modeName: String?
}

extension DictationChanges {
    /// What cleanup changed; `nil` if it changed nothing.
    init?(cleanupOf dictation: InsertedDictation) {
        guard dictation.wasCleanedUp else { return nil }
        self.init(
            isCorrection: false, before: dictation.transcript, after: dictation.text, modeName: dictation.modeName)
    }
}
