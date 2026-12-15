import SwiftUI

/// The text of the capsule. Its parts are joined with " · "; the first says what is
/// happening and stands out, the rest is quieter.
struct OverlayCapsuleText: View {
    let text: String
    /// A sentence about what went wrong, shown as it is.
    var isPlain = false

    var body: some View {
        styled
            .font(.system(size: 13, weight: .medium))
            .multilineTextAlignment(.center)
            .lineLimit(2)
    }

    private var styled: Text {
        let parts = text.components(separatedBy: Self.separator)
        guard !isPlain, parts.count > 1, let first = parts.first else {
            return Text(text).foregroundStyle(GlassColor.text)
        }
        let rest = Self.separator + parts.dropFirst().joined(separator: Self.separator)
        return Text(first).foregroundStyle(GlassColor.text)
            + Text(rest).foregroundStyle(GlassColor.secondaryText)
    }

    private static let separator = " · "
}
