import SwiftUI

/// A row in the list of a settings page. The selected row is a pill: white with dark
/// text on dark glass, as the selected page in the sidebar is, and brand blue with white
/// text on white glass. The row selects itself with a click.
struct SettingsListRow: ViewModifier {
    static let height: CGFloat = 32

    let isSelected: Bool
    let select: () -> Void

    func body(content: Content) -> some View {
        content
            .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
            .foregroundStyle(isSelected ? GlassColor.selectionText : GlassColor.text)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Self.height)
            .contentShape(Rectangle())
            .onTapGesture(perform: select)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction(.default, select)
            .listRowInsets(EdgeInsets(top: 1, leading: 0, bottom: 1, trailing: 0))
            .listRowBackground(
                Capsule(style: .circular)
                    .fill(isSelected ? GlassColor.selectionFill : .clear)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 1)
            )
    }
}

extension View {
    /// The list draws the selection itself: the system's highlight would stand as a bar
    /// behind the pill. A click selects; the arrow keys are the list's, see
    /// `SettingsListDetail`.
    func settingsListRow(isSelected: Bool, select: @escaping () -> Void) -> some View {
        modifier(SettingsListRow(isSelected: isSelected, select: select))
    }
}
