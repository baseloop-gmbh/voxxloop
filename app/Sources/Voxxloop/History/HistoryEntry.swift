import Foundation

/// One inserted dictation, kept only while history is on.
struct HistoryEntry: Codable, Equatable, Sendable, Identifiable {
    var id = UUID()
    var text: String
    var date: Date
}
