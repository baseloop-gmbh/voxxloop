import Foundation
import Observation

/// The user's quick actions, saved as JSON next to the modes. Starts with the built-in
/// actions.
@MainActor
@Observable
final class QuickActionStore {
    private(set) var actions: [QuickAction]

    @ObservationIgnored private let file: JSONFile<[QuickAction]>?

    /// - Parameter file: Where the actions are saved; `nil` keeps them in memory only.
    init(file: JSONFile<[QuickAction]>? = .named("quick-actions.json")) {
        self.file = file
        self.actions = file?.read() ?? QuickAction.builtIn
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

    /// - Parameter translation: Start as a translation into the first language of the
    ///   built-in Translate action, instead of an empty instruction.
    @discardableResult
    func add(translation: Bool = false) -> QuickAction {
        let action = QuickAction(
            id: UUID().uuidString,
            name: translation ? String(localized: "New Translation") : String(localized: "New Action"),
            instruction: translation ? QuickAction.translate.instruction : "",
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
        file?.write(actions)
    }
}
