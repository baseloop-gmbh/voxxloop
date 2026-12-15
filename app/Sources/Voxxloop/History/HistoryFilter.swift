/// Which kept dictations the History tab shows.
enum HistoryFilter: Hashable, Sendable {
    case all
    /// Only those that cleanup changed.
    case cleanedUp
    /// Only those one model cleaned up or wrote.
    case model(String)
    /// Only those from one mode; the name is the one it had in the newest entry.
    case mode(id: String, name: String)

    func includes(_ entry: HistoryEntry) -> Bool {
        switch self {
        case .all: true
        case .cleanedUp: entry.wasCleanedUp
        case .model(let name): entry.cleanupModel == name
        case .mode(let id, _): entry.modeID == id
        }
    }

    /// The model or the mode, for the two kinds that are named after one.
    var name: String? {
        switch self {
        case .all, .cleanedUp: nil
        case .model(let name), .mode(_, let name): name
        }
    }

    var isGeneral: Bool { name == nil }

    var isModel: Bool {
        if case .model = self { true } else { false }
    }

    var isMode: Bool {
        if case .mode = self { true } else { false }
    }
}
