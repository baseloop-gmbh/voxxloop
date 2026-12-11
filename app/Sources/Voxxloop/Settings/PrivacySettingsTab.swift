import SwiftUI

struct PrivacySettingsTab: View {
    let history: DictationHistory

    @State private var isConfirmingClear = false

    var body: some View {
        @Bindable var history = history

        Form {
            Section {
                Toggle("Keep recent dictations", isOn: $history.isEnabled)
                LabeledContent("Kept", value: history.entries.count.formatted())
                Button("Clear History…", role: .destructive) { isConfirmingClear = true }
                    .disabled(history.entries.isEmpty)
            } header: {
                Text("History")
            } footer: {
                Text(
                    "Kept on this Mac only, for the Recent menu. Turning this off deletes them."
                )
                .settingsFooter()
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .confirmationDialog("Clear the history?", isPresented: $isConfirmingClear) {
            Button("Clear History", role: .destructive) { history.clear() }
        } message: {
            Text("The kept dictations are deleted from this Mac.")
        }
    }
}
