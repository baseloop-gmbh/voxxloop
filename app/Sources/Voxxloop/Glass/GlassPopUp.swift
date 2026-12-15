import SwiftUI

/// The glass pill behind a pop-up button, as wide as its title.
struct GlassPopUp: ViewModifier {
    static let height: CGFloat = 26

    func body(content: Content) -> some View {
        content
            .fixedSize()
            .padding(.leading, 10)
            .padding(.trailing, 6)
            .frame(height: Self.height)
            .background(GlassColor.controlFill, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular).strokeBorder(GlassColor.controlStroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    /// A picker as a glass pill that opens a menu.
    func glassPopUp() -> some View {
        labelsHidden()
            .pickerStyle(.menu)
            .buttonStyle(.borderless)
            .labeledContentStyle(.automatic)
            .tint(GlassColor.text)
            .modifier(GlassPopUp())
    }
}
