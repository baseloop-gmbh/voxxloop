/// A named instruction that reworks the text selected in any app (SPEC section 13). The
/// user can edit the built-in actions and add their own; `QuickActionStore` keeps them.
struct QuickAction: Codable, Equatable, Hashable, Sendable, Identifiable {
    /// Longer names and instructions are cut when an action is imported.
    static let maxNameLength = 60
    static let maxInstructionLength = 4_000

    var id: String
    var name: String
    /// What Claude does with the selected text, in the user's words.
    var instruction: String
    /// The global shortcut that runs the action on the current selection.
    var shortcut: ActionShortcut?
    var output = QuickActionOutput.replaceSelection
    var apply = QuickActionApply.directly
    /// The model for this action; empty for the writing model in the Claude settings.
    var model = ""
    /// Language codes, for a translation. Two: the language of the selection is detected
    /// and the text is translated into the other one. One: always into that language.
    /// Empty: the action is not a translation.
    var languages: [String] = []

    var isTranslation: Bool { !languages.isEmpty }

    static let translate = QuickAction(
        id: "translate",
        name: String(localized: "Translate"),
        instruction: """
            Translate faithfully and idiomatically. Keep names, numbers, line breaks and \
            formatting, and match the tone of the original.
            """,
        shortcut: .translateDefault,
        languages: ["de", "en"]
    )

    static let fixSpelling = QuickAction(
        id: "fix-spelling",
        name: String(localized: "Fix spelling and grammar"),
        instruction: """
            Correct spelling, grammar and punctuation. Change nothing else: keep the wording, \
            the tone and the formatting.
            """
    )

    static let shorten = QuickAction(
        id: "shorten",
        name: String(localized: "Shorten"),
        instruction: """
            Shorten the text to about half its length. Keep the key points, the tone and the \
            language.
            """
    )

    static let makeFormal = QuickAction(
        id: "make-formal",
        name: String(localized: "Make formal"),
        instruction: """
            Rewrite the text in a formal, polite register. Keep the meaning, the facts and the \
            language.
            """
    )

    /// The actions a new user starts with, in the order the settings list them.
    static let builtIn: [QuickAction] = [.translate, .fixSpelling, .shorten, .makeFormal]
}

extension QuickAction {
    private enum CodingKeys: String, CodingKey {
        case id, name, instruction, shortcut, output, apply, model, languages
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
    }
}
