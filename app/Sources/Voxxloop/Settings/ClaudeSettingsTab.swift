import SwiftUI

struct ClaudeSettingsTab: View {
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher
    let context: ContextSettings

    var body: some View {
        Form {
            CleanupSection(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher)
            ContextSection(context: context)
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
    }
}
