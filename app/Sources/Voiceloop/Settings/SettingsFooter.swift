import SwiftUI

/// The style of a one-sentence explanation below a settings section.
struct SettingsFooter: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension View {
    func settingsFooter() -> some View {
        modifier(SettingsFooter())
    }
}
