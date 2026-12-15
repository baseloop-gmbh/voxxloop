/// A named instruction that reworks the text selected in any app (SPEC section 13). The
/// user can edit the actions that ship with the app and add their own; `QuickActionStore`
/// keeps them.
struct QuickAction: Codable, Equatable, Hashable, Sendable, Identifiable {
    /// Longer names and instructions are cut when an action is imported.
    static let maxNameLength = 60
    static let maxInstructionLength = 4_000

    var id: String
    var name: String
    /// What Claude does with the selected text, in the user's words.
    var instruction: String
    /// A global shortcut of its own, for an action that is used often. Every action is
    /// reached through the quick action key as well.
    var shortcut: ActionShortcut?
    var output = QuickActionOutput.replaceSelection
    var apply = QuickActionApply.directly
    /// The model for this action; empty for the writing model in the Cleanup settings.
    var model = ""
    /// Language codes, for a translation. Two: the language of the selection is detected
    /// and the text is translated into the other one. One: always into that language.
    /// Empty: the action is not a translation.
    var languages: [String] = []
    /// The languages a shipped action is meant for, such as German for Switch du/Sie. It
    /// is active after installation only where the interface is in one of them. Empty:
    /// for every language.
    var forLanguages: [String] = []

    var isTranslation: Bool { !languages.isEmpty }
}

extension QuickAction {
    private enum CodingKeys: String, CodingKey {
        case id, name, instruction, shortcut, output, apply, model, languages, forLanguages
    }

    /// Everything but id and name is optional, so a file written by hand or by a later
    /// version still loads.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        instruction = try container.decodeIfPresent(String.self, forKey: .instruction) ?? ""
        shortcut = try container.decodeIfPresent(ActionShortcut.self, forKey: .shortcut)
        output = try container.decodeIfPresent(QuickActionOutput.self, forKey: .output) ?? .replaceSelection
        apply = try container.decodeIfPresent(QuickActionApply.self, forKey: .apply) ?? .directly
        model = try container.decodeIfPresent(String.self, forKey: .model) ?? ""
        languages = try container.decodeIfPresent([String].self, forKey: .languages) ?? []
        forLanguages = try container.decodeIfPresent([String].self, forKey: .forLanguages) ?? []
    }
}
