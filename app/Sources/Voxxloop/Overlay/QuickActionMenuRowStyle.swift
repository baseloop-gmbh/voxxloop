import SwiftUI

/// A row of the overlay's own lists: a pill while it is pressed, and when it is the row
/// the keyboard has highlighted. The pill is white on dark glass and brand blue on white
/// glass, as the selected row of a list in the settings is.
struct QuickActionMenuRowStyle: ButtonStyle {
    var isHighlighted = false

    func makeBody(configuration: Configuration) -> some View {
        let isFilled = isHighlighted || configuration.isPressed
        configuration.label
            .foregroundStyle(isFilled ? GlassColor.selectionText : GlassColor.text)
            .background(isFilled ? GlassColor.selectionFill : .clear, in: Capsule(style: .circular))
    }
}
