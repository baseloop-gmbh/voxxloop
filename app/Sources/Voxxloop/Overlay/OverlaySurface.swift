import SwiftUI

/// The background of the overlay's clickable parts: the capsule's material with a
/// hairline and a light shadow, which say that it can be clicked.
struct OverlaySurface<S: InsettableShape>: ViewModifier {
    let shape: S
    /// A card holds text to read, so it is less see-through than the capsule.
    var isCard = false

    func body(content: Content) -> some View {
        content
            .background {
                // The shadow belongs to the fill, so nothing but the shape casts one.
                let shadow = ShadowStyle.drop(
                    color: .black.opacity(isCard ? 0.22 : 0.14), radius: isCard ? 10 : 5, y: 2)
                ZStack {
                    if isCard {
                        shape.fill(Color(nsColor: .windowBackgroundColor).opacity(0.7).shadow(shadow))
                        shape.fill(.regularMaterial)
                    } else {
                        shape.fill(.regularMaterial.shadow(shadow))
                    }
                    shape.strokeBorder(Color.primary.opacity(0.1), lineWidth: 0.5)
                }
            }
    }
}

extension View {
    func overlaySurface<S: InsettableShape>(_ shape: S, isCard: Bool = false) -> some View {
        modifier(OverlaySurface(shape: shape, isCard: isCard))
    }
}
