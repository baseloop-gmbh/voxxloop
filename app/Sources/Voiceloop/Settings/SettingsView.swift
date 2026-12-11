import KeyboardShortcuts
import SwiftUI

/// The settings window. For now only the dictation shortcut; the rest follows in M4.
struct SettingsView: View {
    let hotkey: HotkeyMonitor

    var body: some View {
        Form {
            KeyboardShortcuts.Recorder("Dictation shortcut:", name: .dictation) { _ in
                hotkey.refresh()
            }
            Text("Press it once to start dictating and again to insert the text.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 440)
    }
}
