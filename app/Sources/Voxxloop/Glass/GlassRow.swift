import SwiftUI

/// A row of a glass section: its margins, its height and the thin line that divides it
/// from the row above. `GlassSection` hides the line of its first row.
struct GlassRow: ViewModifier {
    static let lineWidth: CGFloat = 1
    static let minHeight: CGFloat = 42
    /// How far a row's content stands in from the edge of its section.
    static let inset: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Self.inset)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: Self.minHeight, alignment: .leading)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(GlassColor.divider)
                    .frame(height: Self.lineWidth)
            }
    }
}

extension View {
    func glassRow() -> some View {
        modifier(GlassRow())
    }

    /// A text editor as a row. The editor keeps 5 points free on either side of its text,
    /// which is taken back, so the text starts where the labels of the other rows start.
    func glassEditorRow() -> some View {
        padding(.horizontal, -5)
            .glassRow()
    }

    /// The second line of a row's label, which explains the first.
    func glassSubtitle() -> some View {
        font(.callout)
            .foregroundStyle(GlassColor.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}
