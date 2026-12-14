import SwiftUI

/// The small rounded buttons in the overlay: quiet by default, brand blue when they are
/// the main choice or when what they opened is showing.
struct OverlayPillButtonStyle: ButtonStyle {
    enum Kind {
        case quiet, active, prominent
    }

    var kind = Kind.quiet
    var height: CGFloat = 23

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .medium))
            .lineLimit(1)
            // A button is never cut short; the text next to it gives way.
            .fixedSize()
            .foregroundStyle(kind == .quiet ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
            .padding(.horizontal, 11)
            .frame(height: height)
            .background(background(pressed: configuration.isPressed), in: Capsule())
            .contentShape(Capsule())
    }

    private func background(pressed: Bool) -> Color {
        switch kind {
        case .quiet: Color.primary.opacity(pressed ? 0.18 : 0.09)
        case .active, .prominent: Color(nsColor: BrandColor.blue).opacity(pressed ? 0.8 : 1)
        }
    }
}
