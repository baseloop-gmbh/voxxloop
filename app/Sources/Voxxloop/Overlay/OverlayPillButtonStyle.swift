import SwiftUI

/// The small glass pills in the overlay: quiet glass by default, white (navy on white
/// glass) for the most likely next choice, brand blue while what the button opened or
/// started is showing.
struct OverlayPillButtonStyle: ButtonStyle {
    enum Kind {
        case quiet, active, prominent
    }

    var kind = Kind.quiet
    var height: CGFloat = 26

    func makeBody(configuration: Configuration) -> some View {
        Pill(kind: kind, height: height, configuration: configuration)
    }

    private struct Pill: View {
        let kind: Kind
        let height: CGFloat
        let configuration: Configuration

        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 12.5, weight: .medium))
                .lineLimit(1)
                // A button is never cut short; the text next to it gives way.
                .fixedSize()
                .foregroundStyle(foreground)
                .padding(.horizontal, 12)
                .frame(height: height)
                .background {
                    Capsule(style: .circular)
                        .fill(fill)
                        .shadow(color: GlassColor.blue.opacity(kind == .active ? 0.6 : 0), radius: 5)
                }
                .overlay {
                    Capsule(style: .circular).strokeBorder(
                        kind == .quiet ? GlassColor.controlStroke : Color.clear, lineWidth: 1)
                }
                .opacity(isEnabled ? (configuration.isPressed && kind != .quiet ? 0.8 : 1) : 0.45)
                .contentShape(Capsule(style: .circular))
        }

        private var foreground: Color {
            switch kind {
            case .quiet: GlassColor.text
            case .active: .white
            case .prominent: GlassColor.primaryText
            }
        }

        private var fill: Color {
            switch kind {
            case .quiet: configuration.isPressed ? GlassColor.controlPressedFill : GlassColor.controlFill
            case .active: GlassColor.blue
            case .prominent: GlassColor.primaryFill
            }
        }
    }
}
