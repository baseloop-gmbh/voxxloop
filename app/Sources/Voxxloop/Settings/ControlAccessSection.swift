import SwiftUI

/// Which apps voxxloop may insert text into, and the way to the page in System Settings.
struct ControlAccessSection: View {
    let permissions: PermissionMonitor

    var body: some View {
        GlassSection {
            LabeledContent {
                HStack(spacing: 8) {
                    status
                    Button("Open Settings…") { AccessibilityPermission.openSettings() }
                }
            } label: {
                Text("Insert into other apps")
                Text("In System Settings: \(ControlSettingsPane.current.name)")
                    .glassSubtitle()
            }
        } footer: {
            switch permissions.access {
            case .allApps:
                EmptyView()
            case .notAllowed:
                Text("The Setup Guide in the menu shows what to do there.")
                    .settingsFooter()
            case .chosenApps:
                Text(
                    "In an app you did not choose, the text is left on the clipboard. The fn key then needs Input Monitoring. For every app, remove voxxloop there, add it again and click “Override System Protections”."
                )
                .settingsFooter()
            }
        }
        .task { await permissions.watch() }
    }

    @ViewBuilder
    private var status: some View {
        switch permissions.access {
        case .allApps:
            Label("All apps", systemImage: "checkmark.circle.fill")
                .foregroundStyle(GlassColor.positive)
        case .chosenApps:
            Text("Chosen apps only")
                .foregroundStyle(GlassColor.secondaryText)
        case .notAllowed:
            Label("Not allowed", systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(GlassColor.secondaryText)
        }
    }
}
