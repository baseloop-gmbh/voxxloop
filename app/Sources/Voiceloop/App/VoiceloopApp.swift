import SwiftUI

@main
struct VoiceloopApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(
                controller: appDelegate.controller,
                permissions: appDelegate.permissions,
                hotkey: appDelegate.hotkey
            )
        } label: {
            MenuBarIcon(
                state: appDelegate.controller.state,
                transcriberStatus: appDelegate.controller.transcriberStatus,
                pulse: appDelegate.menuBarPulse
            )
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(
                hotkey: appDelegate.hotkey,
                controller: appDelegate.controller,
                cleanup: appDelegate.cleanup,
                apiKeys: appDelegate.apiKeys,
                polisher: appDelegate.polisher
            )
        }
    }
}
