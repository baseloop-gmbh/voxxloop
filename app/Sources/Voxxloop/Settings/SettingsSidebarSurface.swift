import SwiftUI

/// The glass of the settings sidebar: brand blue at the top fading to dark navy in the
/// dark appearance, a lighter blue fading to a deeper one in the light appearance, with
/// a light top edge. Its corners follow those of the window around it. With "Reduce
/// transparency" switched on it is solid.
struct SettingsSidebarSurface: View {
    /// Used before macOS 26, and the least elsewhere.
    static let cornerRadius: CGFloat = 10

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if #available(macOS 26.0, *) {
            surface(in: ConcentricRectangle(corners: .concentric(minimum: .fixed(Self.cornerRadius)), isUniform: true))
        } else {
            surface(in: RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        }
    }

    private func surface(in shape: some Shape) -> some View {
        shape
            .fill(
                LinearGradient(stops: stops, startPoint: .top, endPoint: .bottom)
                    .opacity(reduceTransparency ? 1 : 0.92)
                    .shadow(.drop(color: .black.opacity(colorScheme == .dark ? 0.35 : 0.16), radius: 12, y: 4))
            )
            .overlay {
                // Inset by half its width, so that the line stays inside the shape.
                shape.stroke(
                    LinearGradient(
                        colors: [.white.opacity(0.5), .white.opacity(0.12)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 1
                )
                .padding(0.5)
            }
    }

    private var stops: [Gradient.Stop] {
        colorScheme == .dark
            ? [
                .init(color: Color(red: 0.2, green: 0.44, blue: 0.92), location: 0),
                .init(color: Color(red: 0.14, green: 0.29, blue: 0.7), location: 0.32),
                .init(color: Color(red: 0.08, green: 0.13, blue: 0.37), location: 0.68),
                .init(color: Color(red: 0.05, green: 0.07, blue: 0.19), location: 1),
            ]
            : [
                .init(color: Color(red: 0.35, green: 0.57, blue: 0.98), location: 0),
                .init(color: Color(red: 0.19, green: 0.38, blue: 0.84), location: 1),
            ]
    }
}
