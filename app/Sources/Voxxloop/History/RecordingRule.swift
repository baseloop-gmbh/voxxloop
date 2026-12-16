import Foundation

/// Which recordings "Delete Audio…" and automatic deletion remove.
struct RecordingRule: Equatable, Sendable {
    /// Only recordings at least this many days old; `nil` for any age.
    var days: Int?
    /// Only recordings from this mode; `nil` for every mode.
    var modeID: String?

    func includes(_ entry: HistoryEntry, now: Date = .now) -> Bool {
        if let days, now.timeIntervalSince(entry.date) < Double(days) * 86_400 { return false }
        if let modeID, entry.modeID != modeID { return false }
        return true
    }

    /// The ages offered in the settings, in days.
    static let ages = [7, 14, 30, 90, 180, 365]
}
