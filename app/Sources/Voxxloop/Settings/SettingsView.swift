import SwiftUI

/// The settings window: toolbar tabs as planned in docs/UI.md. The Speech Model tab
/// follows in M6; until then the model status sits in General.
struct SettingsView: View {
    let hotkey: HotkeyMonitor
    let controller: DictationController
    let general: GeneralSettings
    let loginItem: LoginItem
    let microphone: MicrophoneSettings
    let modes: ModeStore
    let vocabulary: VocabularyStore
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher
    let context: ContextSettings
    let history: DictationHistory

    var body: some View {
        TabView {
            GeneralSettingsTab(
                hotkey: hotkey, controller: controller, general: general, loginItem: loginItem, microphone: microphone
            )
            .tabItem { Label("General", systemImage: "gearshape") }
            ModesSettingsTab(store: modes)
                .tabItem { Label("Modes", systemImage: "rectangle.stack") }
            VocabularySettingsTab(store: vocabulary)
                .tabItem { Label("Vocabulary", systemImage: "character.book.closed") }
            ClaudeSettingsTab(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher, context: context)
                .tabItem { Label("Claude", systemImage: "text.badge.checkmark") }
            PrivacySettingsTab(history: history)
                .tabItem { Label("Privacy", systemImage: "hand.raised") }
        }
    }
}
