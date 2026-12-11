import SwiftUI

/// A small, quiet capsule with the overlay's label.
struct OverlayLabelView: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout.weight(.medium))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(.regularMaterial, in: Capsule())
            .frame(maxWidth: 560)
    }
}
