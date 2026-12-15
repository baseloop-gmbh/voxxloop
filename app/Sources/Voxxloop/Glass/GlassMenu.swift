import SwiftUI

/// A menu as a glass pill of a fixed width: the choice made on the left, the arrows at
/// the right edge. For a menu that stands next to other controls and must not move them
/// when its title changes.
struct GlassMenu<Items: View>: View {
    private let title: String
    private let width: CGFloat
    private let items: Items

    init(_ title: String, width: CGFloat, @ViewBuilder items: () -> Items) {
        self.title = title
        self.width = width
        self.items = items()
    }

    var body: some View {
        Menu {
            items
        } label: {
            HStack(spacing: 6) {
                Text(verbatim: title)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(GlassColor.blueText)
            }
            .padding(.horizontal, 12)
            .frame(width: width, height: GlassField.height)
            .contentShape(Capsule(style: .circular))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .background(GlassColor.controlFill, in: Capsule(style: .circular))
        .overlay {
            Capsule(style: .circular).strokeBorder(GlassColor.controlStroke, lineWidth: 1)
                .allowsHitTesting(false)
        }
    }
}
