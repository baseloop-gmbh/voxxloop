import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The quick action key on top; below it the user's actions and the library in the list
/// on the left, the selected action on the right.
struct QuickActionsSettingsTab: View {
    let store: QuickActionStore
    var cleanup: CleanupSettings?

    @State private var selection: QuickAction.ID?
    @State private var isConfirmingDelete = false
    /// A sentence about a file that could not be imported or exported.
    @State private var fileError: String?

    init(store: QuickActionStore, cleanup: CleanupSettings? = nil) {
        self.store = store
        self.cleanup = cleanup
        _selection = State(initialValue: store.defaultAction?.id)
    }

    var body: some View {
        SettingsListDetail(selection: $selection) {
            QuickActionKeySection(actions: store.actions)
        } rows: {
            rows
        } buttons: {
            buttons
        } detail: {
            detail
        }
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

    /// The user's actions in the order of the action list, changed by dragging; then
    /// the shipped actions that can be added.
    @ViewBuilder private var rows: some View {
        Section {
            ForEach(store.actions) { action in
                HStack(spacing: 4) {
                    Text(verbatim: action.name)
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if action.id == store.defaultAction?.id {
                        Image(systemName: "star.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                            .help("Default action")
                            .accessibilityLabel(Text("Default action"))
                    }
                }
                .tag(action.id)
            }
            .onMove { store.move(fromOffsets: $0, toOffset: $1) }
        }
        if !store.libraryActions.isEmpty {
            Section("Library") {
                ForEach(store.libraryActions) { action in
                    HStack(spacing: 4) {
                        Text(verbatim: action.name)
                            .lineLimit(1)
                            .foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                        Button {
                            add(action)
                        } label: {
                            Image(systemName: "plus.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Add to My Actions")
                    }
                    .tag(action.id)
                }
            }
        }
    }

    /// A menu draws its symbol this much further out than a button does. Made up for,
    /// so that the buttons under the list stand where those of Modes stand.
    private static let menuSymbolOffset: CGFloat = 2.5

    @ViewBuilder private var buttons: some View {
        Menu {
            Button("New Action") { selection = store.add().id }
            Button("New Translation") { selection = store.add(translation: true).id }
        } label: {
            Image(systemName: "plus").frame(width: 24, height: 22)
        }
        .padding(.leading, Self.menuSymbolOffset)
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
        .padding(.trailing, Self.menuSymbolOffset)
        .help("Import and Export")
    }

    @ViewBuilder private var detail: some View {
        if let action = selectedAction {
            QuickActionDetailView(
                action: binding(for: action),
                cleanup: cleanup,
                others: store.actions.filter { $0.id != action.id },
                isDefault: action.id == store.defaultAction?.id,
                canReset: store.canReset(id: action.id),
                onMakeDefault: { store.setDefault(id: action.id) },
                onReset: { store.reset(id: action.id) }
            )
            .id(action.id)
        } else if let action = store.libraryActions.first(where: { $0.id == selection }) {
            QuickActionLibraryView(action: action) { add(action) }
                .id(action.id)
        } else {
            Text("Select an action.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// The selected action if it is one of the user's, not one of the library.
    private var selectedAction: QuickAction? {
        selection.flatMap(store.action(id:))
    }

    private func binding(for action: QuickAction) -> Binding<QuickAction> {
        Binding(
            get: { store.action(id: action.id) ?? action },
            set: { store.update($0) }
        )
    }

    private func add(_ action: QuickAction) {
        selection = store.addFromLibrary(id: action.id)?.id ?? selection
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
