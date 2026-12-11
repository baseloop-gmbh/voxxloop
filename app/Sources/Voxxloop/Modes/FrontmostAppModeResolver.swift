import AppKit
import Observation

/// Picks the mode for the frontmost app, unless the user chose one in the menu for the
/// next dictation.
@MainActor
@Observable
final class FrontmostAppModeResolver: ModeResolver {
    /// Chosen in the menu; applies to the next dictation only.
    var overrideID: Mode.ID?

    @ObservationIgnored let store: ModeStore
    @ObservationIgnored private let frontmostBundleID: @MainActor () -> String?

    init(
        store: ModeStore,
        frontmostBundleID: @escaping @MainActor () -> String? = {
            NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        }
    ) {
        self.store = store
        self.frontmostBundleID = frontmostBundleID
    }

    /// The mode the frontmost app would get without an override.
    func automaticMode() -> Mode {
        store.mode(forBundleID: frontmostBundleID())
    }

    func currentMode() -> Mode {
        defer { overrideID = nil }
        if let overrideID, let mode = store.mode(id: overrideID) {
            return mode
        }
        return automaticMode()
    }
}
