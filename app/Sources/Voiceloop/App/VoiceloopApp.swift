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
                transcriberStatus: appDelegate.controller.transcriberStatus
            )
        }
        .menuBarExtraStyle(.menu)

        Settings {
            SettingsView(hotkey: appDelegate.hotkey, controller: appDelegate.controller)
        }
    }
}
