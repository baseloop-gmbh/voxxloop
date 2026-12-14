import Foundation
import Testing

@testable import Voxxloop

/// The action files of the repository's `actions/` folder, read from the source tree and
/// from the app bundle.
struct ActionLibraryTests {
    private static let folder = URL(filePath: #filePath)
        .deletingLastPathComponent()
        .appending(path: "../../../actions")
        .standardized

    private static let english = ActionLibrary(directory: folder, language: "en")
    private static let german = ActionLibrary(directory: folder, language: "de")

    @Test func sevenActionsAreActiveAfterInstallationAndSevenMoreAreInTheLibrary() {
        let library = Self.german
        #expect(
            library.initial == [
                "fix-spelling", "translate", "shorten", "make-formal", "switch-du-sie", "summarise", "agent-prompt",
            ])
        #expect(library.initialActions.map(\.id) == library.initial)
        #expect(
            library.actions.map(\.id).filter { !library.initial.contains($0) } == [
                "make-casual", "simplify", "draft-reply", "decline-politely", "extract-tasks", "commit-message",
                "explain",
            ])
        #expect(library.defaultID == "fix-spelling")
        #expect(library.initial.first == library.defaultID)
    }

    @Test func switchDuSieIsActiveOnlyWhereTheInterfaceIsGerman() {
        #expect(Self.german.initialActions.contains { $0.id == "switch-du-sie" })
        #expect(!Self.english.initialActions.contains { $0.id == "switch-du-sie" })
        // In English it stays in the library.
        #expect(Self.english.action(id: "switch-du-sie")?.forLanguages == ["de"])
        #expect(Self.english.initialActions.count == 6)
    }

    @Test func everyActionShipsInGermanAndEnglish() throws {
        #expect(Self.english.actions.count == 14)
        #expect(Self.english.actions.map(\.id) == Self.german.actions.map(\.id))
        for (english, german) in zip(Self.english.actions, Self.german.actions) {
            // The two files of an action differ in name and instruction only.
            var same = german
            same.name = english.name
            same.instruction = english.instruction
            #expect(same == english, "\(english.id) has different settings in German")
            #expect(german.instruction != english.instruction, "\(english.id) has no German instruction")
        }
        for folder in ["en", "de"] {
            let files = try FileManager.default.contentsOfDirectory(atPath: Self.folder.appending(path: folder).path)
            #expect(Set(files) == Set(Self.english.actions.map { $0.id + ".json" }), "\(folder) has other files")
        }
    }

    @MainActor
    @Test(arguments: ["en", "de"])
    func namesAreShortAndCanBeToldApartWhenSpoken(_ language: String) {
        let library = ActionLibrary(directory: Self.folder, language: language)
        let spoken = library.actions.map { QuickActionStore.spokenForm($0.name) }
        #expect(Set(spoken).count == spoken.count)
        for action in library.actions {
            #expect(!action.name.isEmpty && action.name.count <= 30, "\(action.name) does not fit the list")
            #expect(!action.instruction.isEmpty && action.instruction.count <= QuickAction.maxInstructionLength)
        }
    }

    @Test func settingsAreAsTheIssueListsThem() {
        let library = Self.english
        // Only Translate has a shortcut of its own.
        #expect(library.actions.filter { $0.shortcut != nil }.map(\.id) == ["translate"])
        #expect(library.action(id: "translate")?.languages == ["de", "en"])
        // A summary is read first: on a web page it cannot be inserted anyway.
        #expect(library.action(id: "summarise")?.output == .insertAfter)
        #expect(library.action(id: "summarise")?.apply == .preview)
        #expect(library.action(id: "summarise")?.instruction.contains("no list") == true)
        #expect(library.action(id: "extract-tasks")?.output == .insertAfter)
        for id in ["draft-reply", "decline-politely"] {
            #expect(library.action(id: id)?.output == .insertAfter)
            #expect(library.action(id: id)?.apply == .preview)
        }
        #expect(library.action(id: "commit-message")?.output == .copyToClipboard)
        #expect(library.action(id: "commit-message")?.apply == .directly)
        #expect(library.action(id: "explain")?.output == .copyToClipboard)
        #expect(library.action(id: "explain")?.apply == .preview)
        let replacing = ["fix-spelling", "shorten", "make-formal", "switch-du-sie", "agent-prompt", "make-casual"]
        for id in replacing + ["simplify"] {
            #expect(library.action(id: id)?.output == .replaceSelection)
            #expect(library.action(id: id)?.apply == .directly)
        }
    }

    @Test func aLanguageWithoutFilesGetsTheEnglishOnes() {
        let french = ActionLibrary(directory: Self.folder, language: "fr")
        #expect(french.actions == Self.english.actions)
        // Not German, so Switch du/Sie stays in the library.
        #expect(french.initialActions.count == 6)
    }

    @Test func aMissingFolderIsAnEmptyLibrary() {
        let library = ActionLibrary(directory: URL.temporaryDirectory.appending(path: "no-\(UUID())"), language: "en")
        #expect(library.actions.isEmpty)
        #expect(library.initialActions.isEmpty)
        #expect(ActionLibrary(directory: nil, language: "en").actions.isEmpty)
    }

    @Test func theAppBundlesTheFolder() {
        #expect(ActionLibrary.bundled.actions.count == 14)
        #expect(ActionLibrary.bundled.defaultID == "fix-spelling")
    }

    @MainActor
    @Test func aNewUserStartsWithTheInitialActionsAndTheirDefault() {
        let store = QuickActionStore(file: nil, library: Self.german)
        #expect(store.actions.count == 7)
        #expect(store.defaultAction?.id == "fix-spelling")
        #expect(store.libraryActions.count == 7)
    }
}
