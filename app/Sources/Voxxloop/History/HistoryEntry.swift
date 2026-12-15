import Foundation

/// One inserted dictation, kept only while history is on.
struct HistoryEntry: Codable, Equatable, Sendable, Identifiable {
    var id = UUID()
    /// The text that was inserted, after cleanup.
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

    var wasCleanedUp: Bool { transcript != nil }
}
