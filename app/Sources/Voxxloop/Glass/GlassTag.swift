import SwiftUI

/// One entry of a short list, as a small glass pill: a vocabulary term, an app, a
/// website. With `onRemove` it carries a button that takes it out.
struct GlassTag<Icon: View>: View {
    static var height: CGFloat { 26 }

    private let title: String
    private let isTinted: Bool
    private let icon: Icon
    private let onRemove: (() -> Void)?

    /// - Parameter isTinted: Whether the pill takes the brand blue, as a term does.
    init(
        _ title: String, isTinted: Bool = false, onRemove: (() -> Void)? = nil, @ViewBuilder icon: () -> Icon
    ) {
        self.title = title
        self.isTinted = isTinted
        self.icon = icon()
        self.onRemove = onRemove
    }

    var body: some View {
        HStack(spacing: 6) {
            icon
            Text(verbatim: title)
                .lineLimit(1)
            if let onRemove {
                Button(action: onRemove) {
                    Image(systemName: "xmark")
                        .font(.system(size: 8, weight: .bold))
                        .frame(width: 14, height: 14)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(GlassColor.secondaryText)
                .help("Remove")
                .accessibilityLabel(Text("Remove"))
            }
        }
        .padding(.leading, 10)
        .padding(.trailing, onRemove == nil ? 10 : 6)
        .frame(height: Self.height)
        .background(isTinted ? GlassColor.blue.opacity(0.16) : GlassColor.controlFill, in: Capsule(style: .circular))
        .overlay {
            Capsule(style: .circular).strokeBorder(
                isTinted ? GlassColor.blue.opacity(0.4) : GlassColor.controlStroke, lineWidth: 1)
        }
    }
}

extension GlassTag where Icon == EmptyView {
    init(_ title: String, isTinted: Bool = false, onRemove: (() -> Void)? = nil) {
        self.init(title, isTinted: isTinted, onRemove: onRemove) { EmptyView() }
    }
}
