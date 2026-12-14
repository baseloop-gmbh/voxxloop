import SwiftUI

/// A row of the overlay's own lists: filled in brand blue while it is pressed, and when
/// it is the row the keyboard has highlighted.
struct QuickActionMenuRowStyle: ButtonStyle {
    var isHighlighted = false

    func makeBody(configuration: Configuration) -> some View {
        let isFilled = isHighlighted || configuration.isPressed
        configuration.label
            .foregroundStyle(isFilled ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .background(
                isFilled ? Color(nsColor: BrandColor.blue) : .clear,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}
