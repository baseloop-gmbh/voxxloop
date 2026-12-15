import SwiftUI

/// A line of text to edit as one row of a glass section: the label on the left, the
/// text on the right.
struct GlassTextRow: View {
    private let title: LocalizedStringKey
    @Binding private var text: String
    private let prompt: Text?

    init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) {
        self.title = title
        _text = text
        self.prompt = prompt
    }

    var body: some View {
        LabeledContent(title) {
            // A prompt with a colour of its own loses the alignment of the field, so it
            // stands over the empty field.
            TextField(title, text: $text, prompt: Text(verbatim: ""))
                .labelsHidden()
                .textFieldStyle(.plain)
                .multilineTextAlignment(.trailing)
                .overlay(alignment: .trailing) {
                    if text.isEmpty, let prompt {
                        prompt
                            .foregroundStyle(GlassColor.secondaryText)
                            .lineLimit(1)
                            .allowsHitTesting(false)
                    }
                }
        }
    }
}
