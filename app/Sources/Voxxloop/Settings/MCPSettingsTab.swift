import SwiftUI

/// What AI agents on this Mac get from voxxloop over MCP, a section for each kind of
/// data, and how their apps are connected.
struct MCPSettingsTab: View {
    let access: AgentAccessSettings
    let history: DictationHistory
    let modes: ModeStore
    let openHistory: () -> Void

    private let setup = AgentSetup()

    @State private var isChoosingModes = false
    @Environment(\.openURL) private var openURL

    init(access: AgentAccessSettings, history: DictationHistory, modes: ModeStore, openHistory: @escaping () -> Void) {
        self.access = access
        self.history = history
        self.modes = modes
        self.openHistory = openHistory
    }

    var body: some View {
        GlassForm {
            historySection
            connection
        }
        .settingsPage()
    }

    private var historySection: some View {
        @Bindable var access = access

        return GlassSection {
            Toggle("Let AI agents read the history", isOn: $access.isEnabled)
            if access.isEnabled {
                LabeledContent("Modes they can read") {
                    HStack(spacing: 10) {
                        Text(verbatim: readableTitle)
                            .foregroundStyle(GlassColor.secondaryText)
                            .monospacedDigit()
                        Button("Choose…") { isChoosingModes = true }
                            .popover(isPresented: $isChoosingModes, arrowEdge: .bottom) {
                                ReadableModesForm(access: access, modes: modes)
                            }
                    }
                }
                if !history.isEnabled {
                    SettingsHint(
                        "The history is off, so no new dictations are added.", button: "Open History",
                        action: openHistory)
                }
            }
        } header: {
            Text("History")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                Text(
                    "Agents can then list and search your dictations, for example to write a log of your day. They cannot change them and get no audio."
                )
                Text(
                    "An agent in the cloud, such as Claude, sends what it reads to its provider, also with Local only on."
                )
            }
            .settingsFooter()
        }
    }

    private var connection: some View {
        GlassSection {
            LabeledContent("Claude Code") {
                Button("Copy Command") { ClipboardFallback.leave(setup.claudeCodeCommand, on: .general) }
            }
            LabeledContent("Claude Desktop and others") {
                Button("Copy Configuration") { ClipboardFallback.leave(setup.configuration, on: .general) }
            }
            LabeledContent("Step-by-step guide") {
                Button("Open Website") {
                    if let guide = AgentSetup.guide() { openURL(guide) }
                }
            }
        } header: {
            Text("Connect")
        } footer: {
            Text(
                "Needed once per app. Run the command in a terminal, or add the configuration to the app's MCP configuration file and restart it."
            )
            .settingsFooter()
        }
    }

    /// "All" or "6 of 8".
    private var readableTitle: String {
        let count = modes.modes.count { access.isReadable($0.id) }
        return count == modes.modes.count
            ? String(localized: "All") : String(localized: "\(count) of \(modes.modes.count)")
    }
}
