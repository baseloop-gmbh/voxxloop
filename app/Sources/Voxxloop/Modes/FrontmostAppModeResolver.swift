import AppKit
import Observation

/// Picks the mode for the frontmost app, or for the website open in it, unless the user
/// chose one in the menu for the next dictation.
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
    @ObservationIgnored private let frontmostURL: @MainActor () -> URL?

    init(
        store: ModeStore,
        frontmostBundleID: @escaping @MainActor () -> String? = {
            NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        },
        frontmostURL: @escaping @MainActor () -> URL? = { BrowserPage.frontmostURL() }
    ) {
        self.store = store
        self.frontmostBundleID = frontmostBundleID
        self.frontmostURL = frontmostURL
    }

    /// The mode the frontmost app would get without an override.
    func automaticMode() -> Mode {
        _ = frontmostChanges
        let bundleID = frontmostBundleID()
        // Reading the page address costs a few Accessibility calls; only browsers have one.
        let url = bundleID.map(BrowserPage.browserBundleIDs.contains) == true ? frontmostURL() : nil
        return store.mode(forBundleID: bundleID, url: url)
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
