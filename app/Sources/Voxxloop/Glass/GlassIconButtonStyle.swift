import SwiftUI

/// A round glass button that holds one symbol: add, remove, copy. Brand blue while what
/// it switches is on.
struct GlassIconButtonStyle: ButtonStyle {
    var isActive = false
    var diameter: CGFloat = 28

    func makeBody(configuration: Configuration) -> some View {
        Dot(isActive: isActive, diameter: diameter, configuration: configuration)
    }

    private struct Dot: View {
        let isActive: Bool
        let diameter: CGFloat
        let configuration: Configuration

        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .labelStyle(.iconOnly)
                .font(.system(size: diameter * 0.43, weight: .semibold))
                .foregroundStyle(isActive ? Color.white : GlassColor.text)
                .frame(width: diameter, height: diameter)
                .background {
                    Circle()
                        .fill(fill)
                        .shadow(color: GlassColor.blue.opacity(isActive ? 0.5 : 0), radius: 5)
                }
                .overlay {
                    Circle().strokeBorder(isActive ? Color.clear : GlassColor.controlStroke, lineWidth: 1)
                }
                .opacity(isEnabled ? 1 : 0.4)
                .contentShape(Circle())
        }

        private var fill: Color {
            if isActive { return GlassColor.blue }
            return configuration.isPressed ? GlassColor.controlPressedFill : GlassColor.controlFill
        }
    }
}
