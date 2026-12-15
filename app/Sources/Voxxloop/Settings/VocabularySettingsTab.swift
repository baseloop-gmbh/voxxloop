import SwiftUI

struct VocabularySettingsTab: View {
    let store: VocabularyStore

    /// The width of the arrow between the two fields of a replacement.
    private static let arrowWidth: CGFloat = 20

    var body: some View {
        @Bindable var store = store

        GlassForm {
            GlassSection {
                VocabularyHintsField(hints: $store.vocabulary.hints)
            } header: {
                Text("Hints")
            } footer: {
                Text(
                    "Names and technical terms the speech model and Claude should spell exactly like this. Short lists work best."
                )
                .settingsFooter()
            }

            GlassSection {
                if !store.vocabulary.replacements.isEmpty {
                    HStack(spacing: 8) {
                        Text("Heard")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Color.clear.frame(width: Self.arrowWidth, height: 1)
                        Text("Written")
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Color.clear.frame(width: GlassIconButtonStyle().diameter, height: 1)
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(GlassColor.secondaryText)
                    .padding(.horizontal, GlassRow.inset + 12)
                    .padding(.top, 10)
                    .padding(.bottom, 8)
                    .accessibilityHidden(true)
                }
                ForEach($store.vocabulary.replacements) { $replacement in
                    HStack(spacing: 8) {
                        TextField("Heard", text: $replacement.spoken, prompt: Text("Heard"))
                            .labelsHidden()
                            .glassField()
                        Image(systemName: "arrow.right")
                            .foregroundStyle(GlassColor.blueText)
                            .frame(width: Self.arrowWidth)
                        TextField("Written", text: $replacement.written, prompt: Text("Written"))
                            .labelsHidden()
                            .glassField()
                        Button("Remove", systemImage: "xmark") {
                            store.vocabulary.replacements.removeAll { $0.id == replacement.id }
                        }
                        .buttonStyle(GlassIconButtonStyle())
                        .help("Remove")
                    }
                    .glassRow()
                }
                Button("Add Replacement", systemImage: "plus") {
                    store.vocabulary.replacements.append(Replacement(spoken: "", written: ""))
                }
                .glassRow()
            } header: {
                Text("Replacements")
            } footer: {
                Text("Applied after transcription in every mode. Matches whole words and ignores case.")
                    .settingsFooter()
            }
        }
        .settingsPage()
    }
}
