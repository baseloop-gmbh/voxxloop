import KeyboardShortcuts
import SwiftUI

/// Everything about one quick action: name, whether the quick action key runs it by
/// default, a shortcut of its own, where the result goes, and the instruction for Claude.
struct QuickActionDetailView: View {
    @Binding var action: QuickAction
    /// The other actions, whose shortcuts this one cannot take.
    var others: [QuickAction] = []
    /// Whether the quick action key runs this action when it is pressed and released.
    var isDefault = false
    /// Whether this is a shipped action whose name or instruction was changed.
    var canReset = false
    var onMakeDefault: () -> Void = {}
    var onReset: () -> Void = {}

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $action.name)
            } footer: {
                Text("Select text, start a dictation and say the name to run the action by voice.")
                    .settingsFooter()
            }
            Section {
                LabeledContent("Quick action key") {
                    if isDefault {
                        Text("Default action")
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Make Default", action: onMakeDefault)
                    }
                }
                LabeledContent("Own shortcut") {
                    KeyboardShortcuts.Recorder(shortcut: shortcut)
                        .shortcutValidation(validate)
                }
                Picker("Output", selection: $action.output) {
                    Text("Replace selection").tag(QuickActionOutput.replaceSelection)
                    Text("Insert after selection").tag(QuickActionOutput.insertAfter)
                    Text("Copy to clipboard").tag(QuickActionOutput.copyToClipboard)
                }
                Picker("Apply", selection: $action.apply) {
                    Text("Directly").tag(QuickActionApply.directly)
                    Text("Preview first").tag(QuickActionApply.preview)
                }
                TextField("Model", text: $action.model, prompt: Text("As in Claude settings"))
            } footer: {
                Text(
                    "The default action runs when the quick action key is pressed and released. With Preview first, nothing in the app changes until you click Apply."
                )
                .settingsFooter()
            }
            if action.isTranslation {
                Section {
                    Picker("First language", selection: language(at: 0)) {
                        ForEach(TextLanguage.all) { language in
                            Text(verbatim: language.name).tag(language.code)
                        }
                    }
                    Picker("Second language", selection: language(at: 1)) {
                        Text("None").tag("")
                        Divider()
                        ForEach(TextLanguage.all.filter { $0.code != action.languages.first }) { language in
                            Text(verbatim: language.name).tag(language.code)
                        }
                    }
                } header: {
                    Text("Languages")
                } footer: {
                    Text(languagesFooter)
                        .settingsFooter()
                }
            }
            Section {
                TextEditor(text: $action.instruction)
                    .font(.body)
                    .frame(height: 110)
                    .scrollContentBackground(.hidden)
                if canReset {
                    Button("Reset to Original", action: onReset)
                }
            } header: {
                Text("Instruction")
            } footer: {
                Text("The selected text and this instruction are sent to the Anthropic API.")
                    .settingsFooter()
            }
        }
        .formStyle(.grouped)
    }

    private var languagesFooter: LocalizedStringKey {
        action.languages.count > 1
            ? "The language of the selection is detected and translated into the other one."
            : "The selection is always translated into the first language."
    }

    private var shortcut: Binding<KeyboardShortcuts.Shortcut?> {
        Binding(
            get: { action.shortcut?.shortcut },
            set: { action.shortcut = $0.map(ActionShortcut.init) }
        )
    }

    /// A shortcut can do one thing only: not what the quick action key, the overlay's
    /// keys, the dictation keys or another action already do.
    private func validate(_ shortcut: KeyboardShortcuts.Shortcut) -> KeyboardShortcuts.ValidationResult {
        if let other = others.first(where: { $0.shortcut?.shortcut == shortcut }) {
            return .disallow(reason: String(localized: "“\(other.name)” already uses this shortcut."))
        }
        let own: [KeyboardShortcuts.Name] = [.quickActions, .dictation, .write, .insertLast]
        if QuickActionKey.isReserved(shortcut) || own.contains(where: { $0.shortcut == shortcut }) {
            return .disallow(reason: String(localized: "voxxloop already uses this shortcut."))
        }
        return .allow
    }

    /// The first or the second language of a translation; the second may be none.
    private func language(at index: Int) -> Binding<String> {
        Binding(
            get: { action.languages.indices.contains(index) ? action.languages[index] : "" },
            set: { code in
                var languages = action.languages
                if index < languages.count {
                    languages[index] = code
                } else {
                    languages.append(code)
                }
                // No second language, or the same one twice: a fixed target.
                var seen = Set<String>()
                action.languages = languages.filter { !$0.isEmpty && seen.insert($0).inserted }
            }
        )
    }
}
