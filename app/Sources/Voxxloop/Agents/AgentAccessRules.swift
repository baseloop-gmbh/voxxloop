import Foundation

/// What agents may read, as the app's settings say. Read by the server for every call, so
/// that a change in the settings holds at once.
struct AgentAccessRules: Equatable, Sendable {
    static let enabledKey = "agentAccessEnabled"
    static let hiddenModesKey = "agentAccessHiddenModes"

    var isEnabled = false
    /// The modes whose dictations are kept from agents.
    var hiddenModeIDs: Set<String> = []

    init(isEnabled: Bool = false, hiddenModeIDs: Set<String> = []) {
        self.isEnabled = isEnabled
        self.hiddenModeIDs = hiddenModeIDs
    }

    init(defaults: UserDefaults) {
        isEnabled = defaults.bool(forKey: Self.enabledKey)
        hiddenModeIDs = Set(defaults.stringArray(forKey: Self.hiddenModesKey) ?? [])
    }

    func allows(_ entry: HistoryEntry) -> Bool {
        entry.modeID.map { !hiddenModeIDs.contains($0) } ?? true
    }
}
