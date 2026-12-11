import AppKit
import SwiftUI

struct GeneralSettingsTab: View {
    let hotkey: HotkeyMonitor
    let controller: DictationController
    let general: GeneralSettings
    let loginItem: LoginItem

    var body: some View {
        @Bindable var general = general
        @Bindable var loginItem = loginItem

        Form {
            DictationKeysSection(hotkey: hotkey)

            Section {
                Picker("Language", selection: $general.language) {
                    Text("Automatic").tag(Language?.none)
                    Text(verbatim: "Deutsch").tag(Language?.some(.german))
                    Text(verbatim: "English").tag(Language?.some(.english))
                }
                LabeledContent("Model", value: WhisperKitTranscriber.defaultModelDisplayName)
                LabeledContent("Status", value: controller.transcriberStatus.localizedDescription)
            } header: {
                Text("Speech")
            } footer: {
                Text("Speech is transcribed on this Mac. Audio is never stored or sent anywhere.")
                    .settingsFooter()
            }

            Section("Startup") {
                Toggle("Open at login", isOn: $loginItem.isEnabled)
                if loginItem.needsApproval {
                    SettingsHint(
                        "Allow voxxloop in Login Items.", button: "Open Settings…",
                        action: loginItem.openSystemSettings)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginItem.refresh()
        }
    }
}
