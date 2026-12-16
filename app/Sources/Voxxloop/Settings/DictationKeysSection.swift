import AppKit
import KeyboardShortcuts
import SwiftUI

/// The dictation shortcut and the Globe key, with hints when macOS is in the way.
/// Shown in General and in the first-launch guide.
struct DictationKeysSection: View {
    let hotkey: HotkeyMonitor

    /// Re-read when the app becomes active, for example after a visit to System Settings.
    @State private var globeKeyHasSystemAction = GlobeKeySetting.hasSystemAction

    var body: some View {
        @Bindable var hotkey = hotkey

        GlassSection {
            LabeledContent("Shortcut") {
                ShortcutRecorder(for: .dictation) { _ in
                    hotkey.refresh()
                }
            }
            Toggle("Globe key (fn)", isOn: $hotkey.isFnKeyEnabled)
            LabeledContent("Write from instruction") {
                ShortcutRecorder(for: .write) { _ in
                    hotkey.refresh()
                }
            }
            LabeledContent("Insert last dictation") {
                ShortcutRecorder(for: .insertLast)
            }
            if hotkey.isFnKeyEnabled, hotkey.fnKeyStatus == .needsPermission {
                SettingsHint(
                    "Allow voxxloop in Input Monitoring.",
                    button: "Open Settings…"
                ) {
                    // Puts voxxloop on the list, where the user only has to switch it on.
                    InputMonitoringPermission.request()
                    if let url = InputMonitoringPermission.settingsURL { NSWorkspace.shared.open(url) }
                }
            }
            if hotkey.isFnKeyEnabled, globeKeyHasSystemAction {
                SettingsHint(
                    "In Keyboard settings, set the 🌐 key to do nothing, or macOS reacts to it as well.",
                    button: "Keyboard Settings…",
                    url: GlobeKeySetting.keyboardSettingsURL
                )
            }
        } header: {
            Text("Dictation")
        } footer: {
            Text(
                "Tap to start and stop. Hold to talk and release to insert. Esc cancels. With the write shortcut, what you say is an instruction and Claude writes the text."
            )
            .settingsFooter()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            globeKeyHasSystemAction = GlobeKeySetting.hasSystemAction
        }
    }
}
