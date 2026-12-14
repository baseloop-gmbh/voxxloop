import SwiftUI

/// The list of quick actions above the capsule, in the order of the settings. Opened by
/// the quick action key, with the action highlighted that runs when the modifiers are
/// released; and as the menu of Again, to run an action on the original text.
struct QuickActionListCard: View {
    /// With more actions than this the list scrolls.
    static let visibleRows = 12
    static let rowHeight: CGFloat = 26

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
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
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
        .padding(5)
        .frame(width: 290)
        .overlaySurface(RoundedRectangle(cornerRadius: 12, style: .continuous), isCard: true)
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
        HStack(spacing: 8) {
            if showsKeys {
                // The digit that runs the action; the tenth and later have none.
                Text(verbatim: index < 9 ? "\(index + 1)" : "")
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .opacity(0.6)
                    .frame(width: 10)
            }
            Text(verbatim: action.name)
                .font(.system(size: 13))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            if showsKeys, let shortcut = action.shortcut {
                Text(verbatim: shortcut.shortcut.description)
                    .font(.system(size: 12))
                    .opacity(0.6)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: Self.rowHeight)
        .contentShape(Rectangle())
    }
}
