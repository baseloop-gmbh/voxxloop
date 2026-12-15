import SwiftUI

/// The top line of an overlay card, on its blue glass: the orb with the loop, the
/// action's name, a detail such as the translation direction, and something at the
/// trailing edge.
struct QuickActionCardHeader<Trailing: View>: View {
    let name: String
    var detail: String?
    /// The card waits for another version: a light runs around the loop.
    var isBusy = false
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 8) {
            OverlayOrb(content: isBusy ? .running : .loop)
                .padding(.trailing, 2)
            Text(name)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GlassColor.text)
            if let detail {
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(GlassColor.secondaryText)
            }
            Spacer(minLength: 12)
            trailing
        }
        .lineLimit(1)
        .padding(.leading, 10)
        .padding(.trailing, 12)
        .padding(.top, 10)
        .padding(.bottom, 9)
    }
}
