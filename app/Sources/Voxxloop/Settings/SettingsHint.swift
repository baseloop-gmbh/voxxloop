import AppKit
import SwiftUI

/// A settings row that points at something to fix, with a button that opens the place
/// to fix it.
struct SettingsHint: View {
    let text: LocalizedStringKey
    let button: LocalizedStringKey
    let action: () -> Void

    init(_ text: LocalizedStringKey, button: LocalizedStringKey, url: URL?) {
        self.text = text
        self.button = button
        self.action = {
            if let url { NSWorkspace.shared.open(url) }
        }
    }

    init(_ text: LocalizedStringKey, button: LocalizedStringKey, action: @escaping () -> Void) {
        self.text = text
        self.button = button
        self.action = action
    }

    var body: some View {
        LabeledContent {
            Button(button, action: action)
        } label: {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .foregroundStyle(GlassColor.secondaryText)
        }
    }
}
