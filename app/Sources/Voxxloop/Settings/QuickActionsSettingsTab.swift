import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The list of quick actions on the left, the selected action on the right.
struct QuickActionsSettingsTab: View {
    let store: QuickActionStore

    @State private var selection: QuickAction.ID? = QuickAction.translate.id
    @State private var isConfirmingDelete = false
    /// A sentence about a file that could not be imported or exported.
    @State private var fileError: String?

    var body: some View {
        HStack(spacing: 0) {
            VStack(spacing: 0) {
                List(selection: $selection) {
                    ForEach(store.actions) { action in
                        Text(verbatim: action.name)
                            .lineLimit(1)
                            .tag(action.id)
                    }
                }
                .listStyle(.sidebar)
                Divider()
                HStack(spacing: 0) {
                    Menu {
                        Button("New Action") { selection = store.add().id }
                        Button("New Translation") { selection = store.add(translation: true).id }
                    } label: {
                        Image(systemName: "plus").frame(width: 24, height: 22)
                    }
                    .help("Add Action")
                    Button {
                        isConfirmingDelete = true
                    } label: {
                        Image(systemName: "minus").frame(width: 24, height: 22)
                    }
                    .help("Delete Action")
                    .disabled(selectedAction == nil)
                    Spacer()
                    Menu {
                        Button("Import…", action: importAction)
                        Button("Export…", action: exportAction)
                            .disabled(selectedAction == nil)
                    } label: {
                        Image(systemName: "ellipsis").frame(width: 24, height: 22)
                    }
                    .help("Import and Export")
                }
                .buttonStyle(.borderless)
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize(horizontal: false, vertical: true)
                .padding(4)
            }
            .frame(width: 200)
            Divider()
            if let id = selectedAction?.id {
                QuickActionDetailView(action: binding(for: id), others: store.actions.filter { $0.id != id })
                    .id(id)
            } else {
                Text("Select an action.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .settingsPage()
        .confirmationDialog(
            "Delete “\(selectedAction?.name ?? "")”?", isPresented: $isConfirmingDelete
        ) {
            Button("Delete Action", role: .destructive) {
                guard let id = selectedAction?.id else { return }
                store.delete(id: id)
                selection = store.actions.first?.id
            }
        } message: {
            Text("Its shortcut stops working.")
        }
        .alert(
            fileError ?? "", isPresented: Binding(get: { fileError != nil }, set: { if !$0 { fileError = nil } })
        ) {
            Button("OK") { fileError = nil }
        }
    }

    private var selectedAction: QuickAction? {
        selection.flatMap(store.action(id:))
    }

    private func binding(for id: QuickAction.ID) -> Binding<QuickAction> {
        Binding(
            get: { store.action(id: id) ?? .translate },
            set: { store.update($0) }
        )
    }

    private func importAction() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.prompt = String(localized: "Import")
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            selection = try store.importAction(from: Data(contentsOf: url)).id
        } catch {
            fileError =
                (error as? QuickActionFileError)?.errorDescription ?? QuickActionFileError.notAnAction.errorDescription
        }
    }

    private func exportAction() {
        guard let action = selectedAction else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = action.name + ".json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try store.export(id: action.id)?.write(to: url, options: .atomic)
        } catch {
            fileError = String(localized: "The action could not be saved to this place.")
        }
    }
}
