import Foundation
import Observation

/// The last dictations, for the Recent menu. Off by default; when on, kept as a JSON
/// file on this Mac only. Switching it off deletes what was kept.
@MainActor
@Observable
final class DictationHistory {
    static let limit = 20
    private static let enabledKey = "historyEnabled"

    var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: Self.enabledKey)
            if !isEnabled { clear() }
        }
    }

    /// Newest first.
    private(set) var entries: [HistoryEntry]

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let file: JSONFile<[HistoryEntry]>?

    init(defaults: UserDefaults = .standard, file: JSONFile<[HistoryEntry]>? = .named("history.json")) {
        self.defaults = defaults
        self.file = file
        let enabled = defaults.bool(forKey: Self.enabledKey)
        self.isEnabled = enabled
        self.entries = enabled ? (file?.read() ?? []) : []
    }

    func record(_ text: String, at date: Date = .now) {
        guard isEnabled else { return }
        entries.insert(HistoryEntry(text: text, date: date), at: 0)
        if entries.count > Self.limit {
            entries.removeLast(entries.count - Self.limit)
        }
        file?.write(entries)
    }

    func clear() {
        entries = []
        file?.delete()
    }
}
