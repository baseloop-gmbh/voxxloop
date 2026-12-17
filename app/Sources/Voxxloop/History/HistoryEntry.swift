import Foundation

/// One kept dictation: one that was inserted, while history is on, or one whose audio was
/// kept, also when it failed or history is off.
struct HistoryEntry: Codable, Equatable, Sendable, Identifiable {
    var id = UUID()
    /// The text that was inserted, after cleanup. Empty for a dictation that was never
    /// transcribed and for one kept while only audio was.
    var text: String
    /// What was said, kept only when cleanup changed it. Entries kept before there was
    /// a transcript have none.
    var transcript: String?
    /// The mode the dictation ran in, with its name at the time.
    var modeID: String?
    var modeName: String?
    /// The model that cleaned up or wrote the text: Claude's model ID, or the name of the
    /// model on this Mac. Entries kept before this was recorded, and dictations that
    /// were inserted as said, have none.
    var cleanupModel: String?
    var date: Date
    /// Where the dictation went. Entries kept before this was recorded, and those kept while
    /// it is switched off, have none.
    var target: DictationTarget?
    /// How the audio was made, if it was kept. Stays when the audio is deleted; whether it
    /// is there is up to `RecordingLibrary`.
    var recording: RecordingDetails?
    /// Why the dictation did not end with an inserted text.
    var failure: HistoryFailure?

    var wasCleanedUp: Bool { transcript != nil }

    /// The entry as it is kept while texts are not.
    var withoutText: HistoryEntry {
        var entry = self
        entry.text = ""
        entry.transcript = nil
        entry.cleanupModel = nil
        // A window title can say as much as the text, such as the subject of an email.
        entry.target = nil
        return entry
    }
}
