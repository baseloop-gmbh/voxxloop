import SwiftUI

struct VocabularySettingsTab: View {
    let store: VocabularyStore

    var body: some View {
        @Bindable var store = store

        Form {
            Section {
                TextEditor(text: hintsText)
                    .font(.body)
                    .frame(height: 140)
                    .scrollContentBackground(.hidden)
            } header: {
                Text("Hints")
            } footer: {
                Text(
                    "One term per line. Names and technical terms the speech model and Claude should spell exactly like this. Short lists work best."
                )
                .settingsFooter()
            }

            Section {
                ForEach($store.vocabulary.replacements) { $replacement in
                    HStack {
                        TextField("Heard", text: $replacement.spoken, prompt: Text("Heard"))
                            .labelsHidden()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(.secondary)
                        TextField("Written", text: $replacement.written, prompt: Text("Written"))
                            .labelsHidden()
                        Button {
                            store.vocabulary.replacements.removeAll { $0.id == replacement.id }
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove")
                    }
                }
                Button("Add Replacement") {
                    store.vocabulary.replacements.append(Replacement(spoken: "", written: ""))
                }
            } header: {
                Text("Replacements")
            } footer: {
                Text("Applied after transcription in every mode. Matches whole words and ignores case.")
                    .settingsFooter()
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 520)
    }

    /// One hint per line. Empty lines stay while typing and are ignored when used.
    private var hintsText: Binding<String> {
        Binding(
            get: { store.vocabulary.hints.joined(separator: "\n") },
            set: { store.vocabulary.hints = $0.components(separatedBy: "\n") }
        )
    }
}
