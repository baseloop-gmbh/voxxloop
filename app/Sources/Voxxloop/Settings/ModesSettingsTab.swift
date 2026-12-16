import SwiftUI

/// The list of modes on the left, the selected mode on the right.
struct ModesSettingsTab: View {
    let store: ModeStore
    let cleanup: CleanupSettings
    let claudeModels: ClaudeModelStore

    @State private var selection: Mode.ID? = Mode.defaultID
    @State private var isConfirmingDelete = false

    var body: some View {
        SettingsListDetail(selection: $selection, order: store.modes.map(\.id)) {
            ForEach(store.modes) { mode in
                ModeListRow(mode: mode, backend: mode.polish && cleanup.isEnabled ? cleanup.backend(for: mode) : nil)
                    .settingsListRow(isSelected: selection == mode.id) { selection = mode.id }
            }
        } buttons: {
            Button("Add Mode", systemImage: "plus") {
                selection = store.add().id
            }
            .help("Add Mode")
            Button("Delete Mode", systemImage: "minus") {
                isConfirmingDelete = true
            }
            .help("Delete Mode")
            .disabled(selectedMode?.isDefault ?? true)
            Spacer()
        } detail: {
            if let id = selectedMode?.id {
                ModeDetailView(mode: binding(for: id), cleanup: cleanup, claudeModels: claudeModels)
                    .id(id)
            } else {
                Text("Select a mode.")
                    .foregroundStyle(GlassColor.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .confirmationDialog(
            "Delete “\(selectedMode?.name ?? "")”?", isPresented: $isConfirmingDelete
        ) {
            Button("Delete Mode", role: .destructive) {
                guard let id = selectedMode?.id else { return }
                store.delete(id: id)
                selection = Mode.defaultID
            }
        } message: {
            Text("Its apps use the default mode again.")
        }
    }

    private var selectedMode: Mode? {
        selection.flatMap(store.mode(id:))
    }

    private func binding(for id: Mode.ID) -> Binding<Mode> {
        Binding(
            get: { store.mode(id: id) ?? store.defaultMode },
            set: { store.update($0) }
        )
    }
}
