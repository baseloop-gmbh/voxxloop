import SwiftUI

/// The layout of a settings page with a list on the left and the selected entry on the
/// right, as Modes and Quick Actions have it. The list and its buttons are one box that
/// looks like a section of the form next to it and starts and ends with the page.
struct SettingsListDetail<ID: Hashable, Header: View, Rows: View, Buttons: View, Detail: View>: View {
    @Binding var selection: ID?
    /// Stands above the list and the detail area, across the page.
    @ViewBuilder var header: Header
    /// The rows of the list, each tagged with its ID.
    @ViewBuilder var rows: Rows
    /// The buttons under the list, such as add and delete.
    @ViewBuilder var buttons: Buttons
    /// The selected entry: a grouped form, which brings its own margin.
    @ViewBuilder var detail: Detail

    /// Wide enough for the names of the shipped quick actions.
    static var listWidth: CGFloat { 200 }
    /// The height of a row of the list: the shipped quick actions and the library fit
    /// without scrolling.
    static var listRowHeight: CGFloat { 24 }
    /// How far the list is moved up in its box. The list style keeps 10 points free
    /// above the first row; moved up by this much, the text of that row stands on the
    /// line of the first row of the form next to it.
    static var listRaise: CGFloat { 3.5 }

    var body: some View {
        VStack(spacing: 0) {
            header
            HStack(alignment: .top, spacing: 0) {
                list
                    .frame(width: Self.listWidth)
                    .padding([.leading, .vertical], SettingsPage.margin)
                    .zIndex(1)
                // The form keeps its margin on the left too. Its sections stand as far
                // from the list as they stand from each other.
                detail
                    .padding(.leading, SettingsPage.sectionSpacing - SettingsPage.margin)
            }
        }
        .settingsPage()
    }

    private var list: some View {
        VStack(spacing: 0) {
            List(selection: $selection) {
                rows
                    .listRowSeparator(.hidden)
            }
            .listStyle(.inset)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, Self.listRowHeight)
            .padding(.top, -Self.listRaise)
            Divider()
                .padding(.horizontal, SettingsPage.rowInset)
            HStack(spacing: 0) {
                buttons
            }
            .buttonStyle(.borderless)
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize(horizontal: false, vertical: true)
            // The symbol of the first button starts where the rows' highlight does.
            .padding(.horizontal, 3.5)
            .padding(.vertical, 5)
        }
        .clipped()
        .settingsCard()
    }
}

extension SettingsListDetail where Header == EmptyView {
    init(
        selection: Binding<ID?>, @ViewBuilder rows: () -> Rows, @ViewBuilder buttons: () -> Buttons,
        @ViewBuilder detail: () -> Detail
    ) {
        self.init(selection: selection, header: { EmptyView() }, rows: rows, buttons: buttons, detail: detail)
    }
}
