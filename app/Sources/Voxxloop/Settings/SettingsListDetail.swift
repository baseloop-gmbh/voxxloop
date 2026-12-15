import SwiftUI

/// The layout of a settings page with a list on the left and the selected entry on the
/// right, as Modes and Quick Actions have it. The list and its buttons are one glass
/// card that starts and ends with the page.
struct SettingsListDetail<ID: Hashable, Header: View, Rows: View, Buttons: View, Detail: View>: View {
    @Binding var selection: ID?
    /// The IDs of the rows from top to bottom, for the arrow keys.
    let order: [ID]
    /// Stands above the list and the detail area, across the page.
    @ViewBuilder var header: Header
    /// The rows of the list, each styled with `settingsListRow`.
    @ViewBuilder var rows: Rows
    /// The round buttons under the list, such as add and delete.
    @ViewBuilder var buttons: Buttons
    /// The selected entry: a `GlassForm` with `SettingsPage.detailInsets`.
    @ViewBuilder var detail: Detail

    /// Wide enough for the names of the shipped quick actions.
    static var listWidth: CGFloat { 200 }

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(alignment: .top, spacing: SettingsPage.listSpacing) {
                list
                    .frame(width: Self.listWidth)
                    .padding(.leading, SettingsPage.margin)
                    .padding(.top, SettingsPage.insets.top)
                    .padding(.bottom, SettingsPage.insets.bottom)
                detail
            }
        }
        .settingsPage()
    }

    private var list: some View {
        VStack(spacing: 0) {
            // Without the list's own selection, whose highlight cannot be restyled.
            List {
                rows
                    .listRowSeparator(.hidden)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, SettingsListRow.height)
            .focusable()
            .focusEffectDisabled()
            .onMoveCommand(perform: move)
            .padding(.top, 6)
            HStack(spacing: 8) {
                buttons
            }
            .buttonStyle(GlassIconButtonStyle())
            .fixedSize(horizontal: false, vertical: true)
            .padding(10)
        }
        .clipShape(RoundedRectangle(cornerRadius: GlassCard.cornerRadius, style: .continuous))
        .glassCard()
        .foregroundStyle(GlassColor.text)
    }

    /// The arrow keys select the row above or below.
    private func move(_ direction: MoveCommandDirection) {
        guard let next = Self.neighbour(of: selection, in: order, direction: direction) else { return }
        selection = next
    }

    static func neighbour(of selection: ID?, in order: [ID], direction: MoveCommandDirection) -> ID? {
        guard direction == .up || direction == .down else { return nil }
        guard let selection, let index = order.firstIndex(of: selection) else {
            return direction == .down ? order.first : order.last
        }
        let next = direction == .down ? index + 1 : index - 1
        return order.indices.contains(next) ? order[next] : nil
    }
}

extension SettingsListDetail where Header == EmptyView {
    init(
        selection: Binding<ID?>, order: [ID], @ViewBuilder rows: () -> Rows, @ViewBuilder buttons: () -> Buttons,
        @ViewBuilder detail: () -> Detail
    ) {
        self.init(
            selection: selection, order: order, header: { EmptyView() }, rows: rows, buttons: buttons, detail: detail)
    }
}
