import SwiftUI

/// The box of a section on a glass page: a faint fill with a hairline on dark glass, a
/// white card with a soft shadow on white glass.
struct GlassCard: ViewModifier {
    static let cornerRadius: CGFloat = 14

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        content
            .background {
                shape.fill(GlassColor.cardFill.shadow(.drop(color: GlassColor.cardShadow, radius: 8, y: 2)))
            }
            .overlay {
                shape.strokeBorder(GlassColor.cardStroke, lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func glassCard() -> some View {
        modifier(GlassCard())
    }
}
