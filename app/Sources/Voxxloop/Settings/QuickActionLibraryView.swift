import SwiftUI

/// An action of the library that the user has not added: what it does, and a button to
/// add it. It is edited once it is among the user's actions.
struct QuickActionLibraryView: View {
    let action: QuickAction
    var onAdd: () -> Void = {}

    var body: some View {
        GlassForm(insets: SettingsPage.detailInsets) {
            GlassSection {
                LabeledContent("Name") { Text(verbatim: action.name) }
                LabeledContent("Output") { Text(output) }
                LabeledContent("Apply") { Text(apply) }
            }
            GlassSection {
                Text(verbatim: action.instruction)
                    .foregroundStyle(GlassColor.secondaryText)
                    .textSelection(.enabled)
                    .glassRow()
            } header: {
                Text("Instruction")
            }
            GlassSection {
                Button("Add to My Actions", action: onAdd)
                    .buttonStyle(GlassButtonStyle(kind: .primary))
                    .glassRow()
            } footer: {
                Text(
                    "Adding copies the action into your list. There you can edit it, move it and give it a shortcut."
                )
                .settingsFooter()
            }
        }
    }

    private var output: LocalizedStringKey {
        switch action.output {
        case .replaceSelection: "Replace selection"
        case .insertAfter: "Insert after selection"
        case .copyToClipboard: "Copy to clipboard"
        }
    }

    private var apply: LocalizedStringKey {
        switch action.apply {
        case .directly: "Directly"
        case .preview: "Preview first"
        }
    }
}
