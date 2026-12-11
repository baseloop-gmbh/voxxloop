import AppKit
import Observation

/// Picks the mode for the frontmost app, unless the user chose one in the menu for the
/// next dictation.
@MainActor
@Observable
final class FrontmostAppModeResolver: ModeResolver {
    /// Chosen in the menu; applies to the next dictation only.
    var overrideID: Mode.ID?
    /// Changes when another app comes to the front, so the menu shows the right
    /// automatic mode.
    private(set) var frontmostChanges = 0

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
        _ = frontmostChanges
        return store.mode(forBundleID: frontmostBundleID())
    }

    func startObservingFrontmostApp() {
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.frontmostChanges += 1 }
        }
    }

    func currentMode() -> Mode {
        defer { overrideID = nil }
        if let overrideID, let mode = store.mode(id: overrideID) {
            return mode
        }
        return automaticMode()
    }
}
