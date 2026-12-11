import KeyboardShortcuts
import SwiftUI

/// The settings window. One pane for now, laid out like the future General tab;
/// docs/UI.md plans the rest.
struct SettingsView: View {
    let hotkey: HotkeyMonitor
    let controller: DictationController

    var body: some View {
        Form {
            Section {
                LabeledContent("Shortcut") {
                    KeyboardShortcuts.Recorder(for: .dictation) { _ in
                        hotkey.refresh()
                    }
                }
            } header: {
                Text("Dictation")
            } footer: {
                Text("Press once to start recording and again to insert the text at the cursor.")
                    .settingsFooter()
            }

            Section {
                LabeledContent("Model", value: WhisperKitTranscriber.defaultModelDisplayName)
                LabeledContent("Status", value: controller.transcriberStatus.localizedDescription)
            } header: {
                Text("Speech Model")
            } footer: {
                Text("Speech is transcribed on this Mac. Audio is never stored or sent anywhere.")
                    .settingsFooter()
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
    }
}
