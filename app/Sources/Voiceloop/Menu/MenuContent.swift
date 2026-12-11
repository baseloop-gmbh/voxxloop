import KeyboardShortcuts
import SwiftUI

/// The menu bar menu. Its planned final structure is in docs/UI.md.
struct MenuContent: View {
    let controller: DictationController
    let permissions: PermissionMonitor
    let hotkey: HotkeyMonitor

    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Text(statusText)

        if controller.transcriberStatus == .loading {
            Text("The first start optimizes the model for this Mac and can take a few minutes.")
        }

        if controller.transcriberStatus == .ready {
            Button(controller.state == .recording ? "Stop Dictation" : "Start Dictation") {
                Task { await controller.toggle() }
            }
            .globalKeyboardShortcut(.dictation)
            .disabled(
                controller.state == .transcribing || controller.state == .polishing || controller.state == .inserting)
        }

        if !permissions.isAccessibilityGranted {
            Divider()
            Text("Accessibility access is needed to insert text.")
            Button("Allow Accessibility Access…") {
                AccessibilityPermission.request()
                permissions.startMonitoring()
            }
        }

        Divider()
        Button("Settings…") {
            // A menu bar app is not active, so its windows would open behind others.
            NSApplication.shared.activate()
            openSettings()
        }
        .keyboardShortcut(",")
        Button("About voiceloop") {
            NSApplication.shared.activate()
            NSApplication.shared.orderFrontStandardAboutPanel(nil)
        }
        Button("Quit voiceloop") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private var statusText: String {
        guard controller.transcriberStatus == .ready else {
            return controller.transcriberStatus.localizedDescription
        }

        switch controller.state {
        case .idle, .cancelled:
            if let shortcut = hotkey.shortcutDescription {
                return String(localized: "Ready · Press \(shortcut) to dictate")
            }
            return String(localized: "No dictation shortcut is set. Choose one in Settings.")
        case .recording:
            return String(localized: "Recording…")
        case .transcribing:
            return String(localized: "Transcribing…")
        case .polishing:
            return String(localized: "Cleaning up…")
        case .inserting:
            return String(localized: "Inserting…")
        case .failed(let message):
            return message
        }
    }
}
