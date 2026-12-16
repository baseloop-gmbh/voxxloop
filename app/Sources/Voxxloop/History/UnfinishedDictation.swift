/// A dictation with a saved recording that has not been inserted: what is known about it
/// so far, and why it ended if it did.
struct UnfinishedDictation: Equatable, Sendable {
    var recording: Recording
    var modeID: String?
    var modeName: String?
    /// What was recognised or written by the time it ended; empty if nothing was.
    var text = ""
    /// What was said, when `text` is something else.
    var transcript: String?
    var cleanupModel: String?
    /// `nil` when there is a text and only inserting it failed.
    var failure: HistoryFailure?
}
