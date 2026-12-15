import SwiftUI

/// The list of quick actions above the capsule, in the order of the settings. Opened by
/// holding the quick action key, with the action highlighted that Return runs; and as
/// the menu of Again, to run an action on the original text.
struct QuickActionListCard: View {
    /// With more actions than this the list scrolls.
    static let visibleRows = 12
    static let rowHeight: CGFloat = 34

    let actions: [QuickAction]
    /// The position of the highlighted action, if the keyboard moves through the list.
    var highlighted: Int?
    var header: LocalizedStringKey?
    /// Whether the rows show their digit and the action's own shortcut.
    var showsKeys = true
    var onRun: (Int) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let header {
                Text(header)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(GlassColor.secondaryText)
                    .padding(.horizontal, 12)
                    .padding(.top, 4)
                    .padding(.bottom, 6)
            }
            if actions.count > Self.visibleRows {
                ScrollViewReader { proxy in
                    ScrollView {
                        rows
                    }
                    .frame(height: CGFloat(Self.visibleRows) * Self.rowHeight)
                    .onChange(of: highlighted, initial: true) {
                        if let highlighted, actions.indices.contains(highlighted) {
                            proxy.scrollTo(actions[highlighted].id)
                        }
                    }
                }
            } else {
                rows
            }
        }
        .padding(8)
        .frame(width: 300)
        .overlaySurface(RoundedRectangle(cornerRadius: 24, style: .continuous), kind: .list)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(Array(actions.enumerated()), id: \.element.id) { index, action in
                Button {
                    onRun(index)
                } label: {
                    row(action, at: index)
                }
                .buttonStyle(QuickActionMenuRowStyle(isHighlighted: index == highlighted))
                .id(action.id)
            }
        }
    }

    private func row(_ action: QuickAction, at index: Int) -> some View {
        let isHighlighted = index == highlighted
        return HStack(spacing: 10) {
            if showsKeys {
                // The digit that runs the action, in a glass dot; the tenth and later
                // have none.
                Text(verbatim: index < 9 ? "\(index + 1)" : "")
                    .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                    .foregroundStyle(isHighlighted ? Color.white : GlassColor.text)
                    .frame(width: 22, height: 22)
                    .background(isHighlighted ? Self.highlightedDot : GlassColor.controlFill, in: Circle())
                    .overlay {
                        Circle().strokeBorder(isHighlighted ? Color.clear : GlassColor.controlStroke, lineWidth: 1)
                    }
                    .opacity(index < 9 ? 1 : 0)
            }
            Text(verbatim: action.name)
                .font(.system(size: 13, weight: isHighlighted ? .semibold : .regular))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if showsKeys, let shortcut = action.shortcut {
                Text(verbatim: shortcut.shortcut.description)
                    .font(.system(size: 11.5, weight: .medium))
                    .padding(.horizontal, 8)
                    .frame(height: 20)
                    .background(Self.shortcutFill.opacity(isHighlighted ? 1 : 0), in: Capsule(style: .circular))
                    .opacity(isHighlighted ? 0.75 : 0.6)
            }
        }
        .padding(.leading, showsKeys ? 6 : 12)
        .padding(.trailing, 8)
        .frame(height: Self.rowHeight)
        .contentShape(Capsule(style: .circular))
    }

    /// The dot of the highlighted row: brand blue on the white pill, white glass on the
    /// blue one.
    private static let highlightedDot = GlassColor.dynamic(
        light: NSColor(white: 1, alpha: 0.28), dark: BrandColor.blue)
    private static let shortcutFill = GlassColor.dynamic(
        light: NSColor(white: 1, alpha: 0.3), dark: GlassColor.navy.withAlphaComponent(0.12))
}
