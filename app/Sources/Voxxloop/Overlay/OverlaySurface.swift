import SwiftUI

/// The glass of the overlay's parts: blue glass for the capsule, the same grown into a
/// card with a blue top and dark glass below, and a red tint for the moment something
/// failed. In the light appearance the glass is white with a light blue top. A light
/// edge and a shadow say that it can be clicked. With "Reduce transparency" switched on
/// in macOS the glass is solid.
struct OverlaySurface<S: InsettableShape>: ViewModifier {
    enum Kind {
        /// The capsule.
        case capsule
        /// A card with a header: the preview and the changes.
        case card
        /// A card that is a list from top to bottom.
        case list
        /// The capsule while it says what went wrong.
        case failed
    }

    let shape: S
    var kind = Kind.capsule

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    /// How far down the blue of a card's header reaches.
    private static var headerHeight: CGFloat { 76 }

    func body(content: Content) -> some View {
        content
            .background {
                ZStack(alignment: .top) {
                    if !reduceTransparency {
                        Rectangle().fill(.ultraThinMaterial)
                    }
                    Rectangle().fill(tint)
                        .opacity(reduceTransparency ? 1 : 0.9)
                    if kind == .card {
                        LinearGradient(colors: [header, header.opacity(0)], startPoint: .top, endPoint: .bottom)
                            .frame(height: Self.headerHeight)
                    }
                }
                .clipShape(shape)
                .overlay {
                    shape.strokeBorder(edge, lineWidth: 1)
                }
                // The shadow belongs to the glass, so nothing but the shape casts one.
                .compositingGroup()
                .shadow(
                    color: isDark ? .black.opacity(0.35) : Color(nsColor: GlassColor.navy).opacity(0.2),
                    radius: kind == .capsule || kind == .failed ? 9 : 14, y: 4)
            }
    }

    private var isDark: Bool { colorScheme == .dark }

    private var tint: LinearGradient {
        let colors: [Color]
        switch (kind, isDark) {
        case (.capsule, true):
            colors = [Color(red: 0.21, green: 0.39, blue: 0.84), Color(red: 0.1, green: 0.19, blue: 0.5)]
        case (.card, true):
            colors = [Color(red: 0.055, green: 0.085, blue: 0.21)]
        case (.list, true):
            colors = [
                Color(red: 0.19, green: 0.4, blue: 0.86), Color(red: 0.11, green: 0.21, blue: 0.55),
                Color(red: 0.06, green: 0.09, blue: 0.24),
            ]
        case (.failed, true):
            colors = [Color(red: 0.72, green: 0.24, blue: 0.3), Color(red: 0.44, green: 0.11, blue: 0.17)]
        case (.capsule, false), (.card, false):
            colors = [.white]
        case (.list, false):
            colors = [Color(red: 0.86, green: 0.92, blue: 1), .white, .white]
        case (.failed, false):
            colors = [Color(red: 1, green: 0.91, blue: 0.91), Color(red: 1, green: 0.84, blue: 0.85)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private var header: Color {
        isDark ? Color(red: 0.17, green: 0.33, blue: 0.76) : Color(red: 0.82, green: 0.89, blue: 1)
    }

    private var edge: LinearGradient {
        LinearGradient(
            colors: isDark ? [.white.opacity(0.45), .white.opacity(0.14)] : [.white, .white.opacity(0.6)],
            startPoint: .top, endPoint: .bottom)
    }
}

extension View {
    func overlaySurface<S: InsettableShape>(_ shape: S, kind: OverlaySurface<S>.Kind = .capsule) -> some View {
        modifier(OverlaySurface(shape: shape, kind: kind))
    }
}
