import SwiftUI

/// The buttons of the glass look, as pills: quiet glass by default, filled when a button
/// is the main choice, brand blue when what it stands for is on, red-tinted when it
/// deletes.
struct GlassButtonStyle: ButtonStyle {
    enum Kind {
        case quiet, primary, accent, destructive
    }

    var kind = Kind.quiet
    var height: CGFloat = 28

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
                .font(.system(size: 13, weight: .medium))
                .lineLimit(1)
                .fixedSize()
                .foregroundStyle(foreground)
                .padding(.horizontal, 14)
                .frame(height: height)
                .background {
                    Capsule(style: .circular)
                        .fill(fill)
                        .shadow(color: GlassColor.blue.opacity(kind == .accent ? 0.5 : 0), radius: 6)
                }
                .overlay {
                    Capsule(style: .circular).strokeBorder(stroke, lineWidth: 1)
                }
                .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
                .contentShape(Capsule(style: .circular))
        }

        private var foreground: Color {
            switch kind {
            case .quiet: GlassColor.text
            case .primary: GlassColor.primaryText
            case .accent: .white
            case .destructive: GlassColor.destructive
            }
        }

        private var fill: Color {
            switch kind {
            case .quiet: configuration.isPressed ? GlassColor.controlPressedFill : GlassColor.controlFill
            case .primary: GlassColor.primaryFill
            case .accent: GlassColor.blue
            case .destructive: GlassColor.destructive.opacity(0.14)
            }
        }

        private var stroke: Color {
            switch kind {
            case .quiet: GlassColor.controlStroke
            case .primary, .accent: .clear
            case .destructive: GlassColor.destructive.opacity(0.4)
            }
        }
    }
}
