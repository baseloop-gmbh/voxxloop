import AppKit

/// An app as shown in the Modes settings: its name and icon, looked up by bundle ID.
struct InstalledApp {
    let bundleID: String
    let name: String
    let icon: NSImage
    /// Built-in modes list apps that are not on every Mac.
    let isInstalled: Bool

    /// Names of the apps in the built-in modes, for when one is not installed.
    static let knownNames: [String: String] = [
        "com.mitchellh.ghostty": "Ghostty",
        "com.superlogical.rex": "Rex",
        "com.apple.Terminal": "Terminal",
        "com.googlecode.iterm2": "iTerm",
        "com.microsoft.VSCode": "Visual Studio Code",
        "com.todesktop.230313mzl4w4u92": "Cursor",
        "com.anthropic.claudefordesktop": "Claude",
        "dev.zed.Zed": "Zed",
        "com.microsoft.teams2": "Microsoft Teams",
        "com.tinyspeck.slackmacgap": "Slack",
        "net.whatsapp.WhatsApp": "WhatsApp",
        "com.apple.MobileSMS": "Messages",
        "org.whispersystems.signal-desktop": "Signal",
        "com.microsoft.Outlook": "Microsoft Outlook",
        "com.apple.mail": "Mail",
    ]

    init(bundleID: String) {
        self.bundleID = bundleID
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            icon = NSWorkspace.shared.icon(forFile: url.path)
            isInstalled = true
        } else {
            // The ID is the last resort, so that the entry can still be told apart and removed.
            name = Self.knownNames[bundleID] ?? bundleID
            icon = NSWorkspace.shared.icon(for: .applicationBundle)
            isInstalled = false
        }
    }

    /// Asks the user to pick apps in the Applications folder and returns their bundle IDs.
    @MainActor
    static func choose() -> [String] {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = true
        panel.directoryURL = URL(filePath: "/Applications")
        panel.prompt = String(localized: "Add")
        guard panel.runModal() == .OK else { return [] }
        return panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }
    }
}
