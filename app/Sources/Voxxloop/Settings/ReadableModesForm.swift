import SwiftUI

/// The modes with a check mark for each whose dictations agents may read. In a popover,
/// which stays open while several are changed; a menu closes after each.
struct ReadableModesForm: View {
    let access: AgentAccessSettings
    let modes: ModeStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(modes.modes) { mode in
                Toggle(isOn: isReadable(mode.id)) {
                    Text(verbatim: mode.name)
                }
            }
        }
        // Not the glass switch of the page: it is a whole row.
        .toggleStyle(.checkbox)
        .padding(16)
        .frame(minWidth: 200, alignment: .leading)
    }

    private func isReadable(_ id: Mode.ID) -> Binding<Bool> {
        Binding(get: { access.isReadable(id) }, set: { access.setReadable($0, id) })
    }
}
