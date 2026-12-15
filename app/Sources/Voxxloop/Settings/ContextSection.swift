import SwiftUI

/// The two context settings (SPEC section 5), each saying plainly where the text goes.
struct ContextSection: View {
    let context: ContextSettings

    var body: some View {
        @Bindable var context = context

        GlassSection {
            Toggle(isOn: $context.useSelection) {
                Text("Use selected text")
                Text("What is selected when you start dictating is sent to the Anthropic API with what you say.")
                    .glassSubtitle()
            }
            Toggle(isOn: $context.useClipboard) {
                Text("Include the clipboard")
                Text("The text on the clipboard is sent to the Anthropic API with every dictation.")
                    .glassSubtitle()
            }
        } header: {
            Text("Context")
        } footer: {
            Text(
                "Only in modes that Claude cleans up, never in Terminal or Raw and never with a cleanup on this Mac. Passwords copied from a password manager are never read. Context is not stored."
            )
            .settingsFooter()
        }
    }
}
