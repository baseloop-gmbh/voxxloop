import AppKit
import Observation

/// Owns the long-lived objects and starts them once the app has launched.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let cleanup = CleanupSettings()
    let apiKeys = KeychainAPIKeyStore()
    let polisher: ClaudePolisher
    let controller: DictationController
    let permissions = PermissionMonitor()
    let hotkey = HotkeyMonitor()
    lazy var menuBarPulse = MenuBarPulse(levelMeter: controller.levelMeter)
    private let cancelKey = CancelKeyMonitor()
    private var overlay: OverlayPresenter?

    override init() {
        polisher = ClaudePolisher(keyStore: apiKeys, settings: cleanup)
        controller = DictationController.live(polisher: polisher)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests run inside the app. They must not download the model, listen for
        // the hotkey or show the overlay.
        guard !Self.isRunningTests else { return }

        hotkey.start(isRecording: { [controller] in controller.state == .recording }) { [controller] action in
            // Not awaited, so later key presses still arrive while a dictation runs.
            Task {
                switch action {
                case .start: await controller.start()
                case .stop: await controller.stop()
                case .discard: await controller.discard()
                }
            }
        }
        permissions.startMonitoring()
        observeState()

        let overlay = OverlayPresenter(controller: controller)
        overlay.start()
        self.overlay = overlay

        Task { [controller] in
            await controller.prepare()
        }
    }

    /// Escape cancels only while there is something to cancel, and the menu bar loop
    /// pulses only while a dictation runs.
    private func observeState() {
        withObservationTracking {
            switch controller.state {
            case .recording:
                cancelKey.activate { [controller] in await controller.cancel() }
                menuBarPulse.run(followsVoice: true)
            case .transcribing, .polishing:
                cancelKey.activate { [controller] in await controller.cancel() }
                menuBarPulse.run(followsVoice: false)
            case .inserting:
                cancelKey.deactivate()
            case .idle, .cancelled, .failed:
                cancelKey.deactivate()
                menuBarPulse.stop()
            }
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeState() }
        }
    }

    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
