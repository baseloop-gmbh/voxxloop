import Foundation
import Observation

/// The user's quick actions, saved as JSON next to the modes. Starts with the actions
/// the library marks as active after installation.
@MainActor
@Observable
final class QuickActionStore {
    /// In the order of the settings, which is the order of the action list.
    private(set) var actions: [QuickAction]
    /// The default as the user chose it. That action may be gone by now, see
    /// `defaultAction`.
    private var chosenDefault: QuickAction.ID?

    @ObservationIgnored let library: ActionLibrary
    @ObservationIgnored private let file: JSONFile<QuickActionList>?

    /// - Parameter file: Where the actions are saved; `nil` keeps them in memory only.
    init(file: JSONFile<QuickActionList>? = .named("quick-actions.json"), library: ActionLibrary = .bundled) {
        self.file = file
        self.library = library
        let saved = file?.read()
        self.actions = saved?.actions ?? library.initialActions
        self.chosenDefault = saved?.defaultID ?? library.defaultID
    }

    func action(id: QuickAction.ID) -> QuickAction? {
        actions.first { $0.id == id }
    }

    /// The action whose name was spoken, ignoring case and punctuation: "Translate."
    /// runs Translate.
    func action(spoken transcript: String) -> QuickAction? {
        let spoken = Self.spokenForm(transcript)
        guard !spoken.isEmpty else { return nil }
        return actions.first { Self.spokenForm($0.name) == spoken }
    }

    /// Lowercased words without punctuation, separated by single spaces.
    static func spokenForm(_ text: String) -> String {
        text.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    // MARK: Default and order

    /// What the quick action key runs when it is pressed and released, and what is
    /// highlighted when the list opens. Exactly one action is the default: the one the
    /// user chose, or the first one if that was deleted.
    var defaultAction: QuickAction? {
        chosenDefault.flatMap(action(id:)) ?? actions.first
    }

    func setDefault(id: QuickAction.ID) {
        guard action(id: id) != nil else { return }
        chosenDefault = id
        save()
    }

    /// Moves actions in the list, as `onMove` of a SwiftUI list reports it.
    func move(fromOffsets source: IndexSet, toOffset destination: Int) {
        let moved = source.map { actions[$0] }
        var rest = actions.enumerated().filter { !source.contains($0.offset) }.map(\.element)
        rest.insert(contentsOf: moved, at: destination - source.filter { $0 < destination }.count)
        actions = rest
        save()
    }

    // MARK: Editing

    /// Saves a changed action. A shortcut can belong to one action only: it is taken
    /// from any other action that had it.
    func update(_ action: QuickAction) {
        guard let index = actions.firstIndex(where: { $0.id == action.id }) else { return }
        if let shortcut = action.shortcut {
            for other in actions.indices where other != index && actions[other].shortcut == shortcut {
                actions[other].shortcut = nil
            }
        }
        actions[index] = action
        save()
    }

    /// - Parameter translation: Start as a translation into English with the instruction
    ///   of the shipped Translate action, instead of an empty instruction.
    @discardableResult
    func add(translation: Bool = false) -> QuickAction {
        let action = QuickAction(
            id: UUID().uuidString,
            name: translation ? String(localized: "New Translation") : String(localized: "New Action"),
            instruction: translation ? library.action(id: "translate")?.instruction ?? "" : "",
            languages: translation ? ["en"] : []
        )
        actions.append(action)
        save()
        return action
    }

    func delete(id: QuickAction.ID) {
        actions.removeAll { $0.id == id }
        save()
    }

    // MARK: Library

    /// The shipped actions the user does not have, in the order of the library. A
    /// shipped action that was deleted is here again.
    var libraryActions: [QuickAction] {
        library.actions.filter { action(id: $0.id) == nil }
    }

    /// Copies a shipped action into the user's actions, at the end of the list. From
    /// then on it is edited, moved and deleted like any other.
    @discardableResult
    func addFromLibrary(id: QuickAction.ID) -> QuickAction? {
        guard action(id: id) == nil, var action = library.action(id: id) else { return nil }
        if let shortcut = action.shortcut, actions.contains(where: { $0.shortcut == shortcut }) {
            action.shortcut = nil
        }
        actions.append(action)
        save()
        return action
    }

    /// Whether the name or the instruction of a shipped action differs from what it
    /// shipped with.
    func canReset(id: QuickAction.ID) -> Bool {
        guard let action = action(id: id), let shipped = library.action(id: id) else { return false }
        return action.name != shipped.name || action.instruction != shipped.instruction
    }

    /// Gives a shipped action the name and the instruction it shipped with. Its shortcut
    /// and its other settings stay.
    func reset(id: QuickAction.ID) {
        guard var action = action(id: id), let shipped = library.action(id: id) else { return }
        action.name = shipped.name
        action.instruction = shipped.instruction
        update(action)
    }

    // MARK: Files

    /// The action as a file to share or to carry to another Mac.
    func export(id: QuickAction.ID) throws -> Data? {
        guard let action = action(id: id) else { return nil }
        return try QuickActionFile(action: action).data()
    }

    /// Adds an exported action. One with the id of an action already here replaces it,
    /// so importing a file twice does not make two actions. A shortcut another action
    /// already uses is left out.
    @discardableResult
    func importAction(from data: Data) throws -> QuickAction {
        var action = try QuickActionFile.read(data).action
        action.name = String(
            action.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(QuickAction.maxNameLength))
        action.instruction = String(action.instruction.prefix(QuickAction.maxInstructionLength))
        action.languages = Array(action.languages.prefix(2))
        if action.name.isEmpty {
            action.name = String(localized: "New Action")
        }
        if let shortcut = action.shortcut, actions.contains(where: { $0.id != action.id && $0.shortcut == shortcut }) {
            action.shortcut = nil
        }
        if let index = actions.firstIndex(where: { $0.id == action.id }) {
            actions[index] = action
        } else {
            actions.append(action)
        }
        save()
        return action
    }

    private func save() {
        file?.write(QuickActionList(defaultID: chosenDefault, actions: actions))
    }
}
