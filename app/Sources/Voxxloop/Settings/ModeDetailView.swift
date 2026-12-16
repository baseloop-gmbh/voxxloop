import SwiftUI

/// Everything about one mode: name, apps, how text is inserted and how it is cleaned up.
struct ModeDetailView: View {
    @Binding var mode: Mode
    let cleanup: CleanupSettings
    let claudeModels: ClaudeModelStore

    /// The backend that cleans up in this mode, with "local only" applied; `nil` if
    /// that leaves none.
    private var backend: CleanupBackend? { cleanup.backend(for: mode) }

    /// Cleaned up on this Mac, or not at all: nothing in this mode reaches Claude.
    private var staysOnThisMac: Bool { backend?.isLocal ?? true }

    var body: some View {
        GlassForm(insets: SettingsPage.detailInsets) {
            GlassSection {
                GlassTextRow("Name", text: $mode.name)
            }

            GlassSection {
                if mode.isDefault {
                    Text("Used for every app without a mode of its own.")
                        .foregroundStyle(GlassColor.secondaryText)
                        .glassRow()
                } else {
                    FlowLayout {
                        ForEach(mode.bundleIDs, id: \.self) { bundleID in
                            ModeAppTag(app: InstalledApp(bundleID: bundleID)) {
                                mode.bundleIDs.removeAll { $0 == bundleID }
                            }
                        }
                        Button("Add App…") {
                            let chosen = InstalledApp.choose().filter { !mode.bundleIDs.contains($0) }
                            mode.bundleIDs.append(contentsOf: chosen)
                        }
                        .buttonStyle(GlassButtonStyle(height: GlassTag<EmptyView>.height))
                    }
                    .glassRow()
                }
            } header: {
                Text("Apps")
            } footer: {
                if !mode.isDefault {
                    Text("An app added here leaves the mode it was in before.")
                        .settingsFooter()
                }
            }

            if !mode.isDefault {
                ModeWebsitesSection(websites: $mode.websites)
            }

            GlassSection {
                GlassPicker("Insert by", selection: $mode.insertion) {
                    Text("Pasting").tag(InsertionMethod.paste)
                    Text("Typing").tag(InsertionMethod.type)
                }
            } footer: {
                Text("Typing shows the whole text in terminals instead of a pasted-text placeholder.")
                    .settingsFooter()
            }

            GlassSection {
                Toggle("Clean up dictations", isOn: $mode.polish)
                GlassPicker("Cleaned up by", selection: $mode.cleanupBackend) {
                    Text("As in Cleanup settings").tag(CleanupBackend?.none)
                    Divider()
                    ForEach(CleanupBackend.allCases) { backend in
                        Text(verbatim: backend.title).tag(CleanupBackend?.some(backend))
                    }
                }
                .disabled(!mode.polish)
                if mode.polish {
                    LabeledContent("Processed") {
                        Group {
                            if let backend {
                                Label(backend.location, systemImage: backend.locationSymbol)
                            } else {
                                Text("Not cleaned up while “Local only” is on")
                            }
                        }
                        .foregroundStyle(GlassColor.secondaryText)
                    }
                }
                TextEditor(text: $mode.instructions)
                    .font(.body)
                    .frame(height: 110)
                    .scrollContentBackground(.hidden)
                    .disabled(!mode.polish)
                    .opacity(mode.polish ? 1 : 0.5)
                    .glassEditorRow()
            } header: {
                Text("Cleanup")
            } footer: {
                Text(
                    "Instructions for cleanup, added to the fixed rules. Without selected text, what you say is never answered or carried out, unless you use the write shortcut."
                )
                .settingsFooter()
            }

            if mode.polish, backend != nil {
                GlassSection {
                    if !staysOnThisMac {
                        ClaudeModelPicker(
                            "Model", selection: $mode.cleanupModel, models: claudeModels, forCleanup: true,
                            emptyTitle: "As in Cleanup settings")
                    }
                    GlassPicker("Wait at most", selection: $mode.cleanupTimeout) {
                        Text("4 seconds (default)").tag(Int?.none)
                        Divider()
                        ForEach(Mode.timeouts, id: \.self) { seconds in
                            Text("\(seconds) seconds").tag(Int?.some(seconds))
                        }
                    }
                } footer: {
                    Text(
                        "If cleanup takes longer, your text is inserted as recognised. Larger models need more time. Writing always gets at least 15 seconds."
                    )
                    .settingsFooter()
                }
            }

            GlassSection {
                ClaudeModelPicker(
                    "Model for replies and rewrites", selection: $mode.writingModel, models: claudeModels,
                    emptyTitle: "As in Cleanup settings"
                )
                .disabled(staysOnThisMac)
            } header: {
                Text("Writing")
            } footer: {
                if staysOnThisMac {
                    Text("Writing needs Claude. In this mode nothing is sent to Claude, so the write shortcut is off.")
                        .settingsFooter()
                } else {
                    Text(
                        "For replies, rewrites and texts written from an instruction in this mode, for example a larger model for emails."
                    )
                    .settingsFooter()
                }
            }

            if mode.polish, !staysOnThisMac {
                GlassSection {
                    GlassPicker("Output language", selection: $mode.outputLanguage) {
                        Text("As spoken").tag(Mode.sameAsInput)
                        Divider()
                        ForEach(TextLanguage.all) { language in
                            Text(verbatim: language.name).tag(language.code)
                        }
                    }
                } footer: {
                    Text("Claude writes the text in this language, whatever language you speak.")
                        .settingsFooter()
                }
                GlassSection {
                    GlassPicker("Selected text", selection: $mode.contextUse) {
                        Text("Helps with names and spelling").tag(ContextUse.reference)
                        Text("Can be answered or rewritten").tag(ContextUse.instruction)
                    }
                } footer: {
                    Text(
                        "With “answered or rewritten”, select an email and say “reply that I agree”: Claude writes the reply. Without a selection, what you say is only cleaned up. The write shortcut uses the selection in either setting."
                    )
                    .settingsFooter()
                }

                GlassSection {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("How you write")
                            .foregroundStyle(GlassColor.secondaryText)
                        TextEditor(text: $mode.style)
                            .font(.body)
                            .frame(height: 70)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, -5)
                    }
                    .glassRow()
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Example")
                            .foregroundStyle(GlassColor.secondaryText)
                        TextEditor(text: $mode.example)
                            .font(.body)
                            .frame(height: 90)
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, -5)
                    }
                    .glassRow()
                } header: {
                    Text("Your Style")
                } footer: {
                    Text(
                        "Optional. Greeting and sign-off, du or Sie, emojis, how formal. The example is something you wrote yourself: Claude takes its tone, not its content."
                    )
                    .settingsFooter()
                }
            }
        }
    }
}
