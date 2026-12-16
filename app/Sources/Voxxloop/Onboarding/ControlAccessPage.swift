import SwiftUI

/// The guide page for controlling other apps. Up to macOS 27.2 one button and one switch
/// do it; since 27.3 the user has to add voxxloop by hand and choose how far the access goes, so
/// the page shows both ways.
struct ControlAccessPage: View {
    let permissions: PermissionMonitor
    var pane: ControlSettingsPane = .current

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            StepPage(
                symbol: "accessibility",
                title: "Insert into other apps",
                text:
                    "To put the text at the cursor, voxxloop sends the keystrokes for pasting and typing to the app you are working in. In System Settings this is called “\(pane.name)”.",
                // Chosen apps are a choice, not a setup that stopped half way.
                isDone: permissions.access != .notAllowed,
                doneText: permissions.access == .chosenApps
                    ? "voxxloop can insert text into the apps you chose."
                    : "voxxloop can insert text in every app."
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
            if permissions.access == .chosenApps {
                chosenApps
            }
        }
        .task { await permissions.watch() }
    }

    @ViewBuilder
    private var protectionOverride: some View {
        Button("Open System Settings…", action: allow)
            .buttonStyle(.borderedProminent)
        paragraph(
            "Click + below the list there and choose voxxloop in the Applications folder. macOS then offers two ways:")
        choice(
            "square.grid.2x2.fill", "In every app",
            "Click “Override System Protections”, confirm the five warnings with OK and click “Allow System & App Protection Override”. The fn key works right away."
        )
        choice(
            "checklist", "Only in apps you choose",
            "Click “Choose Apps”, then + again, add your apps and set them to “Always”. Everywhere else the text is left on the clipboard, and the fn key needs Input Monitoring as well."
        )
        paragraph(
            "macOS shows the same warnings for every app that may control others. voxxloop uses the access only to insert text, to read the selection and the text at the cursor, to recognise web pages for your modes and to notice the fn key. While it does, macOS shows an icon in the menu bar."
        )
        .foregroundStyle(.secondary)
    }

    @ViewBuilder
    private var chosenApps: some View {
        paragraph(
            "Everywhere else the text is left on the clipboard. You can add more apps in System Settings: click ⓘ next to voxxloop, then +."
        )
        .foregroundStyle(.secondary)
        paragraph(
            "For every app, remove voxxloop from the list with –, add it again and click “Override System Protections”."
        )
        .foregroundStyle(.secondary)
        Button("Open System Settings…") { AccessibilityPermission.openSettings() }
    }

    private func paragraph(_ text: LocalizedStringKey) -> some View {
        Text(text).fixedSize(horizontal: false, vertical: true)
    }

    private func choice(_ symbol: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(.tint)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                paragraph(text)
            }
        }
        .padding(.vertical, 2)
    }

    private func allow() {
        AccessibilityPermission.request()
        permissions.startMonitoring()
    }
}
