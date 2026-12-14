import SwiftUI

/// The box of a section in the grouped forms, behind something that is not a form: the
/// list of a page with a list and a detail area, and what stands above it.
struct SettingsCard: ViewModifier {
    func body(content: Content) -> some View {
        content.background {
            // The system's own box: it is drawn like the sections of the forms next to
            // it, whatever they look like in this version of macOS.
            GroupBox {
                Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func settingsCard() -> some View {
        modifier(SettingsCard())
    }
}
