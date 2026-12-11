import AppKit
import KeyboardShortcuts
import SwiftUI

/// The settings window. One pane for now, laid out like the future General tab;
/// docs/UI.md plans the rest.
struct SettingsView: View {
    let hotkey: HotkeyMonitor
    let controller: DictationController
    let cleanup: CleanupSettings
    let apiKeys: any APIKeyStore
    let polisher: ClaudePolisher

    /// Re-read when the app becomes active, for example after a visit to System Settings.
    @State private var globeKeyHasSystemAction = GlobeKeySetting.hasSystemAction

    var body: some View {
        @Bindable var hotkey = hotkey

        Form {
            Section {
                LabeledContent("Shortcut") {
                    KeyboardShortcuts.Recorder(for: .dictation) { _ in
                        hotkey.refresh()
                    }
                }
                Toggle("Globe key (fn)", isOn: $hotkey.isFnKeyEnabled)
                if hotkey.isFnKeyEnabled, hotkey.fnKeyStatus == .needsPermission {
                    hint(
                        "Allow voiceloop in Input Monitoring.",
                        button: "Open Settings…",
                        url: InputMonitoringPermission.settingsURL
                    )
                }
                if hotkey.isFnKeyEnabled, globeKeyHasSystemAction {
                    hint(
                        "In Keyboard settings, set the 🌐 key to do nothing, or macOS reacts to it as well.",
                        button: "Keyboard Settings…",
                        url: GlobeKeySetting.keyboardSettingsURL
                    )
                }
            } header: {
                Text("Dictation")
            } footer: {
                Text("Tap to start and stop. Hold to talk and release to insert. Esc cancels.")
                    .settingsFooter()
            }

            CleanupSection(cleanup: cleanup, apiKeys: apiKeys, polisher: polisher)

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
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            globeKeyHasSystemAction = GlobeKeySetting.hasSystemAction
        }
    }

    private func hint(_ text: LocalizedStringKey, button: LocalizedStringKey, url: URL?) -> some View {
        LabeledContent {
            Button(button) {
                if let url {
                    NSWorkspace.shared.open(url)
                }
            }
        } label: {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(.secondary)
        }
    }
}
