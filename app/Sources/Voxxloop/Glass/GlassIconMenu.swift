import SwiftUI

/// A menu behind one symbol, as a round glass button like `GlassIconButtonStyle` draws
/// them. The menu's label is a symbol in a frame of `diameter`.
struct GlassIconMenu: ViewModifier {
    static let diameter: CGFloat = 28

    func body(content: Content) -> some View {
        content
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .tint(GlassColor.text)
            .fixedSize()
            .frame(width: Self.diameter, height: Self.diameter)
            .background(GlassColor.controlFill, in: Circle())
            .overlay {
                Circle().strokeBorder(GlassColor.controlStroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func glassIconMenu() -> some View {
        modifier(GlassIconMenu())
    }
}
