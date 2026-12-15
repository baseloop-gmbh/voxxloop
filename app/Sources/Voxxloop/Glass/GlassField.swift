import SwiftUI

/// A text field as a pill that is darker than the glass around it.
struct GlassField: ViewModifier {
    static let height: CGFloat = 28

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .padding(.horizontal, 12)
            .frame(height: Self.height)
            .background(GlassColor.fieldFill, in: Capsule(style: .circular))
            .overlay {
                Capsule(style: .circular).strokeBorder(GlassColor.fieldStroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func glassField() -> some View {
        modifier(GlassField())
    }
}
