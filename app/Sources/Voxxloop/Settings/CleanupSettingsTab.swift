import SwiftUI

/// The Cleanup page: where dictations are cleaned up, the model on this Mac, Claude's
/// key and models, and the context that goes to Claude.
struct CleanupSettingsTab: View {
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher
    let models: CleanupModelStore
    let context: ContextSettings

    var body: some View {
        Form {
            CleanupBackendSection(cleanup: cleanup)
            LocalCleanupSection(models: models)
            ClaudeSection(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher)
            ContextSection(context: context)
        }
        .formStyle(.grouped)
        .settingsPage()
        .onAppear { models.refresh() }
    }
}
