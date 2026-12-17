import SwiftUI

/// Whether AI agents on this Mac may read the history, in which modes, and how they are
/// connected.
struct AgentAccessSection: View {
    let access: AgentAccessSettings
    let modes: ModeStore

    private let setup = AgentSetup()

    var body: some View {
        @Bindable var access = access

        GlassSection {
            Toggle("Let AI agents read the history", isOn: $access.isEnabled)
            if access.isEnabled {
                LabeledContent("Modes they can read") {
                    GlassMenu(readableTitle, width: 150) {
                        ForEach(modes.modes) { mode in
                            Toggle(mode.name, isOn: isReadable(mode.id))
                        }
                    }
                    .accessibilityLabel(Text("Modes they can read"))
                    .accessibilityValue(Text(verbatim: readableTitle))
                }
                LabeledContent("Claude Code") {
                    Button("Copy Command") { ClipboardFallback.leave(setup.claudeCodeCommand, on: .general) }
                        .help("Run it in a terminal once")
                }
                LabeledContent("Claude Desktop and others") {
                    Button("Copy Configuration") { ClipboardFallback.leave(setup.configuration, on: .general) }
                        .help("For the app's MCP configuration file")
                }
            }
        } header: {
            Text("AI Agents")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    "Apps on this Mac that support MCP can then list and search your dictations, for example to write a log of your day. They cannot change them and get no audio."
                )
                Text(
                    "An agent in the cloud, such as Claude, sends what it reads to its provider, also with Local only on."
                )
            }
            .settingsFooter()
        }
    }

    private func isReadable(_ id: Mode.ID) -> Binding<Bool> {
        Binding(get: { access.isReadable(id) }, set: { access.setReadable($0, id) })
    }

    /// "All" or "6 of 8".
    private var readableTitle: String {
        let count = modes.modes.count { access.isReadable($0.id) }
        return count == modes.modes.count
            ? String(localized: "All") : String(localized: "\(count) of \(modes.modes.count)")
    }
}
