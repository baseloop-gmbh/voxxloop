import Foundation

/// The quick actions that ship with the app: the files of the repository's `actions/`
/// folder, bundled as they are. Some are active after installation, the others can be
/// added in the settings. Needs no network and no account.
struct ActionLibrary: Sendable {
    /// Every shipped action in the interface language, in the order of the index.
    let actions: [QuickAction]
    /// The actions a new user starts with, in the order the settings list them.
    let initial: [QuickAction.ID]
    /// What the quick action key runs when it is pressed and released, until the user
    /// chooses another action.
    let defaultID: QuickAction.ID?
    /// The interface language, as a two-letter code.
    let language: String

    /// The index of the folder: which actions there are and in which order.
    private struct Index: Decodable {
        var initial: [String]
        var `default`: String?
        var library: [String]
    }

    static let fallbackLanguage = "en"

    /// The library in the app bundle, in the language the interface is shown in.
    static let bundled = ActionLibrary(
        directory: Bundle.main.url(forResource: "actions", withExtension: nil),
        language: Bundle.main.preferredLocalizations.first.map { String($0.prefix(2)) } ?? fallbackLanguage)

    init(actions: [QuickAction], initial: [QuickAction.ID], defaultID: QuickAction.ID?, language: String) {
        self.actions = actions
        self.initial = initial
        self.defaultID = defaultID
        self.language = language
    }

    /// Reads `index.json` and one file per action from the folder of the language, or
    /// from the English folder where the language has none. A missing folder or a file
    /// that is not an action leaves that part out.
    init(directory: URL?, language: String) {
        guard let directory, let data = try? Data(contentsOf: directory.appending(path: "index.json")),
            let index = try? JSONDecoder().decode(Index.self, from: data)
        else {
            Log.settings.error("The action library could not be read")
            self.init(actions: [], initial: [], defaultID: nil, language: language)
            return
        }
        let actions = (index.initial + index.library).compactMap { id -> QuickAction? in
            for folder in [language, Self.fallbackLanguage] {
                let url = directory.appending(path: folder).appending(path: id + ".json")
                if let data = try? Data(contentsOf: url), let file = try? QuickActionFile.read(data) {
                    return file.action
                }
            }
            Log.settings.error("Library action \(id, privacy: .public) could not be read")
            return nil
        }
        self.init(actions: actions, initial: index.initial, defaultID: index.default, language: language)
    }

    func action(id: QuickAction.ID) -> QuickAction? {
        actions.first { $0.id == id }
    }

    /// The actions that are active after installation. An action meant for certain
    /// languages is among them only if the interface is in one of them.
    var initialActions: [QuickAction] {
        initial.compactMap(action(id:)).filter { $0.forLanguages.isEmpty || $0.forLanguages.contains(language) }
    }
}
