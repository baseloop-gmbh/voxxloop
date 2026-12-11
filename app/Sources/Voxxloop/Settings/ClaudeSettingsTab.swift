import SwiftUI

struct ClaudeSettingsTab: View {
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher

    var body: some View {
        Form {
            CleanupSection(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher)
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
    }
}
