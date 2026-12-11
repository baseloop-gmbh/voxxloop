import Foundation
import Observation

/// The user's modes, saved as JSON. Starts with the built-in modes. The default mode
/// always exists and cannot be deleted.
@MainActor
@Observable
final class ModeStore {
    private(set) var modes: [Mode]

    @ObservationIgnored private let file: JSONFile<[Mode]>?

    /// - Parameter file: Where the modes are saved; `nil` keeps them in memory only.
    init(file: JSONFile<[Mode]>? = .named("modes.json")) {
        self.file = file
        var modes = file?.read() ?? Mode.builtIn
        if !modes.contains(where: \.isDefault) {
            modes.insert(.standard, at: 0)
        }
        self.modes = modes
    }

    var defaultMode: Mode {
        modes.first(where: \.isDefault) ?? .standard
    }

    func mode(id: Mode.ID) -> Mode? {
        modes.first { $0.id == id }
    }

    /// The mode for an app: the one that lists it, otherwise the default mode.
    func mode(forBundleID bundleID: String?) -> Mode {
        guard let bundleID else { return defaultMode }
        return modes.first { $0.bundleIDs.contains(bundleID) } ?? defaultMode
    }

    /// Saves a changed mode. An app added to it is taken out of any other mode, and the
    /// default mode never lists apps.
    func update(_ mode: Mode) {
        guard let index = modes.firstIndex(where: { $0.id == mode.id }) else { return }
        var mode = mode
        if mode.isDefault { mode.bundleIDs = [] }
        let added = Set(mode.bundleIDs).subtracting(modes[index].bundleIDs)
        for other in modes.indices where other != index {
            modes[other].bundleIDs.removeAll { added.contains($0) }
        }
        modes[index] = mode
        save()
    }

    /// Adds a mode with the default mode's cleanup settings and no apps.
    @discardableResult
    func add() -> Mode {
        let base = defaultMode
        let mode = Mode(
            id: UUID().uuidString,
            name: String(localized: "New Mode"),
            bundleIDs: [],
            insertion: base.insertion,
            polish: base.polish,
            instructions: base.instructions,
            contextUse: base.contextUse
        )
        modes.append(mode)
        save()
        return mode
    }

    func delete(id: Mode.ID) {
        guard let mode = mode(id: id), !mode.isDefault else { return }
        modes.removeAll { $0.id == id }
        save()
    }

    private func save() {
        file?.write(modes)
    }
}
