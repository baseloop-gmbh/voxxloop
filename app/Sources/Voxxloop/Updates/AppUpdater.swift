import Foundation
import Observation
import Sparkle

/// Updates through Sparkle (SPEC section 12). Stays off, with its menu item and setting
/// hidden, until the build carries a feed and a public key.
@MainActor
@Observable
final class AppUpdater {
    /// Whether this build can update itself.
    let isAvailable: Bool
    private(set) var canCheckForUpdates = false

    /// Sparkle keeps this setting itself; the default comes from Info.plist.
    var checksAutomatically: Bool {
        get {
            access(keyPath: \.checksAutomatically)
            return controller?.updater.automaticallyChecksForUpdates ?? false
        }
        set {
            withMutation(keyPath: \.checksAutomatically) {
                controller?.updater.automaticallyChecksForUpdates = newValue
            }
        }
    }

    @ObservationIgnored private let controller: SPUStandardUpdaterController?
    @ObservationIgnored private var observation: NSKeyValueObservation?

    init(bundle: Bundle = .main) {
        #if DEBUG
            // A debug build installed in place of the release would update itself to it.
            isAvailable = false
        #else
            isAvailable = Self.isConfigured(info: bundle.infoDictionary ?? [:])
        #endif
        controller =
            isAvailable
            ? SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
            : nil
    }

    /// Whether the Info.plist names a feed and a public key.
    nonisolated static func isConfigured(info: [String: Any]) -> Bool {
        let feed = (info["SUFeedURL"] as? String).flatMap(URL.init(string:))
        let key = (info["SUPublicEDKey"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        return feed?.scheme == "https" && !key.isEmpty
    }

    func start() {
        guard let controller else { return }
        controller.startUpdater()
        observation = controller.updater.observe(\.canCheckForUpdates, options: [.initial, .new]) {
            [weak self] _, change in
            let value = change.newValue ?? false
            Task { @MainActor in self?.canCheckForUpdates = value }
        }
        Log.settings.info("Updater started")
    }

    func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }
}
