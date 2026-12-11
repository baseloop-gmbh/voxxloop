import AppKit

/// Owns the long-lived objects and starts them once the app has launched.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let controller = DictationController.live()
    let permissions = PermissionMonitor()
    let hotkey = HotkeyMonitor()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests run inside the app. They must not download the model or listen for
        // the hotkey.
        guard !Self.isRunningTests else { return }

        hotkey.start { [controller] in
            await controller.toggle()
        }
        permissions.startMonitoring()
        Task { [controller] in
            await controller.prepare()
        }
    }

    private static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }
}
