import SwiftUI

@main
struct VoxxloopApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(
                controller: appDelegate.controller,
                permissions: appDelegate.permissions,
                hotkey: appDelegate.hotkey,
                modeResolver: appDelegate.modeResolver,
                history: appDelegate.history,
                review: appDelegate.review,
                updater: appDelegate.updater,
                showOnboarding: { appDelegate.showOnboarding() },
                showAccessGuide: { appDelegate.showOnboarding(at: .accessibility) }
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
                permissions: appDelegate.permissions,
                hotkey: appDelegate.hotkey,
                controller: appDelegate.controller,
                general: appDelegate.general,
                loginItem: appDelegate.loginItem,
                microphone: appDelegate.microphone,
                speechModels: appDelegate.speechModels,
                sounds: appDelegate.sounds,
                updater: appDelegate.updater,
                modes: appDelegate.modes,
                quickActions: appDelegate.quickActionStore,
                vocabulary: appDelegate.vocabulary,
                cleanup: appDelegate.cleanup,
                apiKeys: appDelegate.apiKeys,
                polisher: appDelegate.claudePolisher,
                cleanupModels: appDelegate.cleanupModels,
                claudeModels: appDelegate.claudeModels,
                context: appDelegate.contextSettings,
                history: appDelegate.history,
                reprocessor: appDelegate.reprocessor,
                player: appDelegate.player,
                agentAccess: appDelegate.agentAccess
            )
        }
        // Every tab has the same fixed size, so the window keeps its size too.
        .windowResizability(.contentSize)
    }
}
