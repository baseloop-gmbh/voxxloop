import SwiftUI

/// The list of modes on the left, the selected mode on the right.
struct ModesSettingsTab: View {
    let store: ModeStore

    @State private var selection: Mode.ID? = Mode.defaultID
    @State private var isConfirmingDelete = false

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(store.modes) { mode in
                        Text(mode.name).tag(mode.id)
                    }
                }
                .listStyle(.sidebar)
                Divider()
                HStack(spacing: 0) {
                    Button {
                        selection = store.add().id
                    } label: {
                        Image(systemName: "plus").frame(width: 24, height: 22)
                    }
                    .help("Add Mode")
                    Button {
                        isConfirmingDelete = true
                    } label: {
                        Image(systemName: "minus").frame(width: 24, height: 22)
                    }
                    .help("Delete Mode")
                    .disabled(selectedMode?.isDefault ?? true)
                    Spacer()
                }
                .buttonStyle(.borderless)
                .padding(4)
            }
            .frame(width: 180)

            Divider()

            if let id = selectedMode?.id {
                ModeDetailView(mode: binding(for: id))
                    .id(id)
            } else {
                Text("Select a mode.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: 720, height: 520)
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
