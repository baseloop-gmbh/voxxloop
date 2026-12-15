import SwiftUI

/// Everything about one mode: name, apps, how text is inserted and how it is cleaned up.
struct ModeDetailView: View {
    @Binding var mode: Mode
    let cleanup: CleanupSettings

    /// The backend that cleans up in this mode, with "local only" applied; `nil` if
    /// that leaves none.
    private var backend: CleanupBackend? { cleanup.backend(for: mode) }

    /// Cleaned up on this Mac, or not at all: nothing in this mode reaches Claude.
    private var staysOnThisMac: Bool { backend?.isLocal ?? true }

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $mode.name)
            }

            Section {
                if mode.isDefault {
                    Text("Used for every app without a mode of its own.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(mode.bundleIDs, id: \.self) { bundleID in
                        ModeAppRow(app: InstalledApp(bundleID: bundleID)) {
                            mode.bundleIDs.removeAll { $0 == bundleID }
                        }
                    }
                    Button("Add App…") {
                        let chosen = InstalledApp.choose().filter { !mode.bundleIDs.contains($0) }
                        mode.bundleIDs.append(contentsOf: chosen)
                    }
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

            Section {
                Picker("Insert by", selection: $mode.insertion) {
                    Text("Pasting").tag(InsertionMethod.paste)
                    Text("Typing").tag(InsertionMethod.type)
                }
            } footer: {
                Text("Typing shows the whole text in terminals instead of a pasted-text placeholder.")
                    .settingsFooter()
            }

            Section {
                Toggle("Clean up dictations", isOn: $mode.polish)
                Picker("Cleaned up by", selection: $mode.cleanupBackend) {
                    Text("As in Cleanup settings").tag(CleanupBackend?.none)
                    Divider()
                    ForEach(CleanupBackend.allCases) { backend in
                        Text(verbatim: backend.title).tag(CleanupBackend?.some(backend))
                    }
                }
                .disabled(!mode.polish)
                if mode.polish {
                    LabeledContent("Processed") {
                        if let backend {
                            Label(backend.location, systemImage: backend.locationSymbol)
                        } else {
                            Text("Not cleaned up while “Local only” is on")
                        }
                    }
                }
                TextEditor(text: $mode.instructions)
                    .font(.body)
                    .frame(height: 110)
                    .scrollContentBackground(.hidden)
                    .disabled(!mode.polish)
                    .opacity(mode.polish ? 1 : 0.5)
            } header: {
                Text("Cleanup")
            } footer: {
                Text(
                    "Instructions for cleanup, added to the fixed rules. Without selected text, what you say is never answered or carried out, unless you use the write shortcut."
                )
                .settingsFooter()
            }

            Section {
                TextField("Model for writing", text: $mode.writingModel, prompt: Text("As in Cleanup settings"))
                    .disabled(staysOnThisMac)
            } header: {
                Text("Writing")
            } footer: {
                if staysOnThisMac {
                    Text("Writing needs Claude. In this mode nothing is sent to Claude, so the write shortcut is off.")
                        .settingsFooter()
                } else {
                    Text(
                        "For replies, rewrites and texts written from an instruction in this mode, for example a larger model for emails. Empty uses the model from the Cleanup settings."
                    )
                    .settingsFooter()
                }
            }

            if mode.polish, !staysOnThisMac {
                Section {
                    Picker("Output language", selection: $mode.outputLanguage) {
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
                Section {
                    Picker("Selected text", selection: $mode.contextUse) {
                        Text("Helps with names and spelling").tag(ContextUse.reference)
                        Text("Can be answered or rewritten").tag(ContextUse.instruction)
                    }
                } footer: {
                    Text(
                        "With “answered or rewritten”, select an email and say “reply that I agree”: Claude writes the reply. Without a selection, what you say is only cleaned up. The write shortcut uses the selection in either setting."
                    )
                    .settingsFooter()
                }

                Section {
                    Text("How you write")
                    TextEditor(text: $mode.style)
                        .font(.body)
                        .frame(height: 70)
                        .scrollContentBackground(.hidden)
                    Text("Example")
                    TextEditor(text: $mode.example)
                        .font(.body)
                        .frame(height: 90)
                        .scrollContentBackground(.hidden)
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
        .formStyle(.grouped)
    }
}
