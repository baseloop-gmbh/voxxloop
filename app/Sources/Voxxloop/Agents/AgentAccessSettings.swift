import Foundation
import Observation

/// Whether AI agents on this Mac may read the history, and which modes are kept from
/// them. Off by default.
@MainActor
@Observable
final class AgentAccessSettings {
    var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: AgentAccessRules.enabledKey) }
    }

    private(set) var hiddenModeIDs: Set<Mode.ID> {
        didSet { defaults.set(hiddenModeIDs.sorted(), forKey: AgentAccessRules.hiddenModesKey) }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let rules = AgentAccessRules(defaults: defaults)
        isEnabled = rules.isEnabled
        hiddenModeIDs = rules.hiddenModeIDs
    }

    func isReadable(_ id: Mode.ID) -> Bool {
        !hiddenModeIDs.contains(id)
    }

    func setReadable(_ isReadable: Bool, _ id: Mode.ID) {
        if isReadable {
            hiddenModeIDs.remove(id)
        } else {
            hiddenModeIDs.insert(id)
        }
    }
}
