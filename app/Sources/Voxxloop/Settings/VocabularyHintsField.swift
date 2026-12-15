import SwiftUI

/// The vocabulary hints as tags, with a field at the end that adds one with Return or a
/// comma, or when the field is left. A tag's button takes it out.
struct VocabularyHintsField: View {
    @Binding var hints: [String]

    @State private var draft = ""
    @SwiftUI.FocusState private var isAdding: Bool

    var body: some View {
        FlowLayout {
            ForEach(Self.terms(hints), id: \.self) { term in
                GlassTag(term, isTinted: true) {
                    hints = Self.terms(hints).filter { $0 != term }
                }
            }
            TextField("Add a word…", text: $draft)
                .labelsHidden()
                .textFieldStyle(.plain)
                .frame(width: 150, height: GlassTag<EmptyView>.height)
                .focused($isAdding)
                .onSubmit { add(draft) }
                .onChange(of: isAdding) {
                    if !isAdding { add(draft) }
                }
                .onDisappear { add(draft) }
                .onChange(of: draft) {
                    // A comma ends a term, so several can be typed or pasted in a row.
                    guard draft.contains(",") else { return }
                    add(draft)
                }
        }
        .padding(.vertical, 4)
        .glassRow()
    }

    /// The hints that say something, each once: empty lines of an older list are left out.
    static func terms(_ hints: [String]) -> [String] {
        var seen = Set<String>()
        return hints.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    private func add(_ text: String) {
        guard !text.isEmpty else { return }
        hints = Self.terms(hints + text.components(separatedBy: ","))
        draft = ""
    }
}
