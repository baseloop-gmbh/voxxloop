import AppKit

/// Picks the mode whose apps include the frontmost app, or the default mode.
@MainActor
struct FrontmostAppModeResolver: ModeResolver {
    var modes: [Mode] = Mode.builtIn
    var fallback: Mode = .standard

    func currentMode() -> Mode {
        Self.mode(forBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier, in: modes, fallback: fallback)
    }

    nonisolated static func mode(forBundleID bundleID: String?, in modes: [Mode], fallback: Mode) -> Mode {
        guard let bundleID else { return fallback }
        return modes.first { $0.bundleIDs.contains(bundleID) } ?? fallback
    }
}
