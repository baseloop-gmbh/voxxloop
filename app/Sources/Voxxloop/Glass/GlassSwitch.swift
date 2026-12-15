import SwiftUI

/// The switch of the glass look: brand blue with a soft glow when on.
struct GlassSwitch: View {
    static let size = CGSize(width: 38, height: 22)

    let isOn: Bool

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Capsule(style: .circular)
            .fill(isOn ? AnyShapeStyle(Self.on) : AnyShapeStyle(GlassColor.switchOff))
            .shadow(color: GlassColor.blue.opacity(isOn && isEnabled ? 0.55 : 0), radius: 5)
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(.white)
                    .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                    .padding(2)
            }
            .frame(width: Self.size.width, height: Self.size.height)
            .opacity(isEnabled ? 1 : 0.45)
    }

    private static let on = LinearGradient(
        colors: [Color(red: 0.27, green: 0.57, blue: 1), Color(red: 0.12, green: 0.4, blue: 0.96)],
        startPoint: .top, endPoint: .bottom)
}
