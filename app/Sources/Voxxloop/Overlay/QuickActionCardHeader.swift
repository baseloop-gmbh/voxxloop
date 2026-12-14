import SwiftUI

/// The top line of an overlay card: the loop, the action's name, a detail such as the
/// translation direction, and something at the trailing edge.
struct QuickActionCardHeader<Trailing: View>: View {
    let name: String
    var detail: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 7) {
            LoopGlyphView()
                .fill(Color(nsColor: BrandColor.blue))
                .frame(width: 20, height: 9)
            Text(name)
                .font(.system(size: 12, weight: .semibold))
            if let detail {
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            trailing
        }
        .lineLimit(1)
        .padding(.horizontal, 14)
        .padding(.top, 11)
        .padding(.bottom, 9)
    }
}
