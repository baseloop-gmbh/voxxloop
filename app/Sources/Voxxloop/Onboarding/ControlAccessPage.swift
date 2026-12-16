import SwiftUI

/// The guide page for controlling other apps. Up to macOS 27.2 one button and one switch
/// do it; since 27.3 the user has to add voxxloop by hand, so the page says how.
struct ControlAccessPage: View {
    let permissions: PermissionMonitor
    var pane: ControlSettingsPane = .current

    var body: some View {
        StepPage(
            symbol: "accessibility",
            title: "Insert into other apps",
            text:
                "To put the text at the cursor, voxxloop sends the keystrokes for pasting and typing to the app you are working in. In System Settings this is called “\(pane.name)”.",
            isDone: permissions.access == .allApps,
            doneText: "voxxloop can insert text in every app."
        ) {
            switch pane {
            case .accessibility, .deviceControl:
                Button("Allow Access…", action: allow)
                    .buttonStyle(.borderedProminent)
                Text("In System Settings, turn on voxxloop. This page notices it by itself.")
                    .foregroundStyle(.secondary)
            case .protectionOverride:
                protectionOverride
            }
        }
        .task { await permissions.watch() }
    }

    @ViewBuilder
    private var protectionOverride: some View {
        if permissions.access == .chosenApps {
            Label(
                "So far voxxloop can insert only into the apps you chose. For every app, select voxxloop in the list, remove it with – and add it again:",
                systemImage: "exclamationmark.triangle.fill"
            )
            .symbolRenderingMode(.multicolor)
            .fixedSize(horizontal: false, vertical: true)
        }
        Button("Open System Settings…", action: allow)
            .buttonStyle(.borderedProminent)
        VStack(alignment: .leading, spacing: 8) {
            instruction(1, "Click + below the list and choose voxxloop in the Applications folder.")
            instruction(2, "Click “Override System Protections” on the left, not the blue button.")
            instruction(3, "Confirm the warnings. This page notices it by itself.")
        }
        .padding(.vertical, 4)
        Text(
            "macOS shows the same warnings for every app that may control others. voxxloop uses the access to insert text, to read the selection and the text at the cursor, to recognise web pages for your modes and to notice the fn key. While it does, macOS shows an icon in the menu bar."
        )
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        Text(
            "With “Choose Apps” voxxloop inserts only into the apps you add there. Everywhere else the text is left on the clipboard."
        )
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func instruction(_ number: Int, _ text: LocalizedStringKey) -> some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "\(number).circle.fill").foregroundStyle(.tint)
        }
    }

    private func allow() {
        AccessibilityPermission.request()
        permissions.startMonitoring()
    }
}
