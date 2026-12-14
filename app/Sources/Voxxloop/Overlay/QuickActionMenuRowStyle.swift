import SwiftUI

/// A row of the overlay's own menu: filled in brand blue while it is pressed.
struct QuickActionMenuRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(configuration.isPressed ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .background(
                configuration.isPressed ? Color(nsColor: BrandColor.blue) : .clear,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
