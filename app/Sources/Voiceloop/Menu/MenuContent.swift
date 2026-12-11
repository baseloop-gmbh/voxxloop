import SwiftUI

/// The menu bar menu: status, start/stop, missing permissions, version, quit.
struct MenuContent: View {
    let controller: DictationController
    let permissions: PermissionMonitor
    let shortcut: String?
    let version: AppVersion

    var body: some View {
        Text(statusText)

        if controller.transcriberStatus == .loading {
            Text("The first start optimizes the model for this Mac and can take a few minutes.")
        }

        if controller.transcriberStatus == .ready {
            Button(controller.state == .recording ? "Stop Dictation" : "Start Dictation") {
                Task { await controller.toggle() }
            }
            .disabled(controller.state == .transcribing || controller.state == .inserting)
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
        Text("Version \(version.description)")
        Button("Quit voiceloop") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }

    private var statusText: String {
        switch controller.transcriberStatus {
        case .notPrepared, .loading:
            return String(localized: "Preparing the speech model…")
        case .downloading(let fraction):
            let percent = fraction.formatted(.percent.precision(.fractionLength(0)))
            return String(localized: "Downloading the speech model… \(percent)")
        case .failed(let message):
            return message
        case .ready:
            break
        }

        switch controller.state {
        case .idle, .cancelled:
            if let shortcut {
                return String(localized: "Press \(shortcut) to dictate.")
            }
            return String(localized: "Ready.")
        case .recording:
            return String(localized: "Recording…")
        case .transcribing:
            return String(localized: "Transcribing…")
        case .inserting:
            return String(localized: "Inserting…")
        case .failed(let message):
            return message
        }
    }
}
