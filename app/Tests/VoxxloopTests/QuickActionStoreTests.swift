import Carbon.HIToolbox
import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct QuickActionStoreTests {
    @Test func startsWithTheActionsTheLibraryMarksAsInitial() {
        let store = QuickActionStore(file: nil, library: .sample)
        #expect(store.actions.map(\.id) == ["translate", "fix-spelling", "shorten", "make-formal"])
        #expect(Set(store.actions.map(\.id)).count == store.actions.count)
        #expect(store.action(id: "translate")?.languages == ["de", "en"])
        #expect(store.action(id: "translate")?.shortcut == .translateDefault)
        #expect(store.actions.filter { $0.shortcut != nil }.count == 1)
    }

    @Test func actionsSurviveARestart() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "actions-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = QuickActionStore(file: JSONFile(url: url), library: .sample)
        var added = store.add()
        added.name = "Reply politely"
        added.instruction = "Write a polite reply."
        added.output = .insertAfter
        added.apply = .preview
        added.shortcut = ActionShortcut(keyCode: kVK_ANSI_P, modifiers: controlKey | optionKey)
        store.update(added)

        let reloaded = QuickActionStore(file: JSONFile(url: url), library: .sample)
        #expect(reloaded.actions.count == QuickAction.samples.count + 1)
        #expect(reloaded.action(id: added.id) == added)
    }

    @Test func aDeletedBuiltInActionStaysDeleted() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "actions-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }

        QuickActionStore(file: JSONFile(url: url), library: .sample).delete(id: QuickAction.shorten.id)
        #expect(QuickActionStore(file: JSONFile(url: url), library: .sample).action(id: QuickAction.shorten.id) == nil)
    }

    @Test func aShortcutBelongsToOneActionOnly() throws {
        let store = QuickActionStore(file: nil, library: .sample)
        var shorten = try #require(store.action(id: "shorten"))
        shorten.shortcut = .translateDefault
        store.update(shorten)

        #expect(store.action(id: "shorten")?.shortcut == .translateDefault)
        #expect(store.action(id: "translate")?.shortcut == nil)
    }

    @Test func aNewTranslationHasOneTargetLanguage() {
        let action = QuickActionStore(file: nil, library: .sample).add(translation: true)
        #expect(action.languages.count == 1)
        #expect(action.isTranslation)
    }

    // MARK: Default and order

    @Test func theLibraryNamesTheDefaultUntilTheUserChoosesAnother() {
        let store = QuickActionStore(file: nil, library: .sample)
        #expect(store.defaultAction?.id == "fix-spelling")

        store.setDefault(id: "shorten")
        #expect(store.defaultAction?.id == "shorten")
        store.setDefault(id: "not-there")
        #expect(store.defaultAction?.id == "shorten")
    }

    @Test func withTheDefaultDeletedTheFirstActionIsTheDefault() {
        let store = QuickActionStore(file: nil, library: .sample)
        store.delete(id: "fix-spelling")
        #expect(store.defaultAction?.id == "translate")
    }

    @Test func draggingChangesTheOrder() {
        let store = QuickActionStore(file: nil, library: .sample)
        // The last action to the top, as a list reports it.
        store.move(fromOffsets: [3], toOffset: 0)
        #expect(store.actions.map(\.id) == ["make-formal", "translate", "fix-spelling", "shorten"])
        // The first action behind the second.
        store.move(fromOffsets: [0], toOffset: 2)
        #expect(store.actions.map(\.id) == ["translate", "make-formal", "fix-spelling", "shorten"])
        // The default is an action, not a position.
        #expect(store.defaultAction?.id == "fix-spelling")
    }

    @Test func defaultAndOrderSurviveARestart() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "actions-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = QuickActionStore(file: JSONFile(url: url), library: .sample)
        store.setDefault(id: "shorten")
        store.move(fromOffsets: [2], toOffset: 0)

        let reloaded = QuickActionStore(file: JSONFile(url: url), library: .sample)
        #expect(reloaded.defaultAction?.id == "shorten")
        #expect(reloaded.actions.map(\.id) == ["shorten", "translate", "fix-spelling", "make-formal"])
    }

    // MARK: Library

    @Test func theLibraryOffersTheShippedActionsTheUserDoesNotHave() {
        let store = QuickActionStore(file: nil, library: .sample)
        #expect(store.libraryActions.map(\.id) == ["summarise"])

        let added = store.addFromLibrary(id: "summarise")
        #expect(added == .summarise)
        #expect(store.actions.last == .summarise)
        #expect(store.libraryActions.isEmpty)
        // Adding it twice does not make two.
        #expect(store.addFromLibrary(id: "summarise") == nil)
        #expect(store.actions.count == QuickAction.samples.count + 1)
    }

    @Test func aDeletedShippedActionIsInTheLibraryAgain() {
        let store = QuickActionStore(file: nil, library: .sample)
        store.delete(id: "shorten")
        #expect(store.libraryActions.map(\.id) == ["shorten", "summarise"])
    }

    @Test func aLibraryActionLosesAShortcutThatIsTaken() throws {
        let store = QuickActionStore(file: nil, library: .sample)
        store.delete(id: "translate")
        var shorten = try #require(store.action(id: "shorten"))
        shorten.shortcut = .translateDefault
        store.update(shorten)

        #expect(store.addFromLibrary(id: "translate")?.shortcut == nil)
        #expect(store.action(id: "shorten")?.shortcut == .translateDefault)
    }

    @Test func anEditedShippedActionCanBeResetToItsText() throws {
        let store = QuickActionStore(file: nil, library: .sample)
        #expect(!store.canReset(id: "shorten"))

        var shorten = try #require(store.action(id: "shorten"))
        shorten.name = "Kürzer"
        shorten.instruction = "Make it a third."
        shorten.apply = .preview
        store.update(shorten)
        #expect(store.canReset(id: "shorten"))

        store.reset(id: "shorten")
        #expect(store.action(id: "shorten")?.name == QuickAction.shorten.name)
        #expect(store.action(id: "shorten")?.instruction == QuickAction.shorten.instruction)
        // Its other settings are the user's.
        #expect(store.action(id: "shorten")?.apply == .preview)
        #expect(!store.canReset(id: "shorten"))
    }

    @Test func anActionOfTheUsersOwnCannotBeReset() {
        let store = QuickActionStore(file: nil, library: .sample)
        #expect(!store.canReset(id: store.add().id))
    }

    // MARK: By voice

    @Test(arguments: ["Translate", "translate.", " Translate! ", "TRANSLATE"])
    func aSpokenNameFindsItsAction(_ transcript: String) {
        #expect(QuickActionStore(file: nil, library: .sample).action(spoken: transcript)?.id == "translate")
    }

    @Test func aSpokenNameOfSeveralWordsFindsItsAction() {
        #expect(
            QuickActionStore(file: nil, library: .sample).action(spoken: "Fix spelling and grammar.")?.id
                == "fix-spelling")
    }

    @Test(arguments: ["Translate this into French", "Please reply that I agree", "", "…"])
    func anythingElseIsNotAnAction(_ transcript: String) {
        #expect(QuickActionStore(file: nil, library: .sample).action(spoken: transcript) == nil)
    }

    // MARK: Import and export

    @Test func anExportedActionImportsIdentically() throws {
        let source = QuickActionStore(file: nil, library: .sample)
        var action = source.add()
        action.name = "Reply politely"
        action.instruction = "Write a polite reply.\nKeep it short."
        action.shortcut = ActionShortcut(keyCode: kVK_ANSI_P, modifiers: controlKey | optionKey)
        action.output = .insertAfter
        action.apply = .preview
        action.model = "some-model"
        source.update(action)
        let data = try #require(try source.export(id: action.id))

        let other = QuickActionStore(file: nil, library: .sample)
        let imported = try other.importAction(from: data)

        #expect(imported == action)
        #expect(other.action(id: action.id) == action)
        #expect(other.actions.count == QuickAction.samples.count + 1)
    }

    @Test func importingTwiceReplacesInsteadOfAddingAgain() throws {
        let store = QuickActionStore(file: nil, library: .sample)
        var translate = try #require(store.action(id: "translate"))
        let data = try #require(try store.export(id: "translate"))
        translate.languages = ["fr", "en"]
        store.update(translate)

        try store.importAction(from: data)
        try store.importAction(from: data)

        #expect(store.actions.count == QuickAction.samples.count)
        #expect(store.action(id: "translate")?.languages == ["de", "en"])
    }

    @Test func anImportedShortcutThatIsTakenIsLeftOut() throws {
        var action = QuickAction(id: "other", name: "Other", instruction: "Do it.")
        action.shortcut = .translateDefault
        let store = QuickActionStore(file: nil, library: .sample)

        let imported = try store.importAction(from: QuickActionFile(action: action).data())

        #expect(imported.shortcut == nil)
        #expect(store.action(id: "translate")?.shortcut == .translateDefault)
    }

    @Test func anExportIsATextFileWithSettingsOnly() throws {
        let data = try #require(try QuickActionStore(file: nil, library: .sample).export(id: "translate"))
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(json["format"] as? String == "voxxloop-quick-action")
        #expect(json["version"] as? Int == 1)
        let action = try #require(json["action"] as? [String: Any])
        #expect(
            Set(action.keys) == [
                "apply", "forLanguages", "id", "instruction", "languages", "model", "name", "output", "shortcut",
            ])
    }

    @Test func aFileWithOnlyANameAndAnIDLoadsWithDefaults() throws {
        let data = Data(#"{"format":"voxxloop-quick-action","version":1,"action":{"id":"x","name":"X"}}"#.utf8)
        let action = try QuickActionStore(file: nil, library: .sample).importAction(from: data)
        #expect(action.output == .replaceSelection)
        #expect(action.apply == .directly)
        #expect(action.shortcut == nil)
        #expect(!action.isTranslation)
    }

    @Test(arguments: [
        #"{"id":"x","name":"X"}"#, #"{"format":"something-else","version":1,"action":{"id":"x","name":"X"}}"#,
        "not json",
    ])
    func otherFilesAreRefused(_ content: String) {
        #expect(throws: QuickActionFileError.notAnAction) {
            try QuickActionStore(file: nil, library: .sample).importAction(from: Data(content.utf8))
        }
    }

    @Test func aFileFromANewerVersionIsRefused() {
        let data = Data(#"{"format":"voxxloop-quick-action","version":2,"action":{"id":"x","name":"X"}}"#.utf8)
        #expect(throws: QuickActionFileError.newerVersion) {
            try QuickActionStore(file: nil, library: .sample).importAction(from: data)
        }
    }

    @Test func overlongImportedTextIsCut() throws {
        let action = QuickAction(
            id: "long", name: String(repeating: "n", count: 500), instruction: String(repeating: "i", count: 9_000),
            languages: ["de", "en", "fr"])
        let imported = try QuickActionStore(file: nil, library: .sample).importAction(
            from: QuickActionFile(action: action).data())
        #expect(imported.name.count == QuickAction.maxNameLength)
        #expect(imported.instruction.count == QuickAction.maxInstructionLength)
        #expect(imported.languages == ["de", "en"])
    }
}
