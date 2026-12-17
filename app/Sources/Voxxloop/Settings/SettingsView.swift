import SwiftUI

/// The settings window: glass over the desktop, with the sidebar as a floating capsule
/// on the left and the selected page on the right, as planned in docs/UI.md.
struct SettingsView: View {
    let permissions: PermissionMonitor
    let hotkey: HotkeyMonitor
    let controller: DictationController
    let general: GeneralSettings
    let loginItem: LoginItem
    let microphone: MicrophoneSettings
    let speechModels: SpeechModelSettings
    let sounds: DictationSounds
    let updater: AppUpdater
    let modes: ModeStore
    let quickActions: QuickActionStore
    let vocabulary: VocabularyStore
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher
    let cleanupModels: CleanupModelStore
    let claudeModels: ClaudeModelStore
    let context: ContextSettings
    let history: DictationHistory
    let reprocessor: HistoryReprocessor
    let player: RecordingPlayer
    let agentAccess: AgentAccessSettings

    /// The page shown first. Set by the snapshot tests to render another one.
    @State var tab: SettingsTab = .general

    /// The height of the page title above every page.
    private static let titleHeight: CGFloat = 66
    private static let height = SettingsPage.height + titleHeight

    /// The height of the title bar, which the content reaches under; a usual one until the
    /// window is measured.
    @State private var titleBarHeight: CGFloat = 52

    var body: some View {
        HStack(spacing: 0) {
            SettingsSidebar(
                selection: $tab, status: controller.transcriberStatus, modelName: speechModels.selected.name)
            VStack(alignment: .leading, spacing: 0) {
                Text(tab.title)
                    .font(.system(size: 22, weight: .bold))
                    .padding(.horizontal, SettingsPage.margin + 4)
                    .frame(height: Self.titleHeight, alignment: .bottom)
                    .accessibilityAddTraits(.isHeader)
                page
                    // A scroll view next to the title bar draws its content under it, which
                    // is where the page title stands.
                    .clipped()
            }
        }
        .frame(height: Self.height)
        .ignoresSafeArea(edges: .top)
        // The window adds its title bar to the height of its content.
        .frame(height: Self.height - titleBarHeight)
        .foregroundStyle(GlassColor.text)
        .tint(GlassColor.blue)
        .background(GlassWindowBackground())
        .background(SettingsWindowChrome { titleBarHeight = $0 })
        .settingsTitleBarHidden()
    }

    @ViewBuilder private var page: some View {
        switch tab {
        case .general:
            GeneralSettingsTab(
                permissions: permissions, hotkey: hotkey, general: general, loginItem: loginItem,
                microphone: microphone, sounds: sounds,
                updater: updater)
        case .modes:
            ModesSettingsTab(store: modes, cleanup: cleanup, claudeModels: claudeModels)
        case .quickActions:
            QuickActionsSettingsTab(store: quickActions, claudeModels: claudeModels, cleanup: cleanup)
        case .vocabulary:
            VocabularySettingsTab(store: vocabulary)
        case .cleanup:
            CleanupSettingsTab(
                cleanup: cleanup, apiKeys: apiKeys, polisher: polisher, models: cleanupModels,
                claudeModels: claudeModels, context: context)
        case .speechModel:
            SpeechModelSettingsTab(models: speechModels, controller: controller)
        case .history:
            HistorySettingsTab(
                history: history, modes: modes, reprocessor: reprocessor, player: player)
        case .mcp:
            MCPSettingsTab(access: agentAccess, history: history, modes: modes) { tab = .history }
        }
    }
}
