import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct DictationHistoryTests {
    /// A history on a log in a fresh temporary folder, which `defer` removes.
    private struct Setup {
        let defaults = UserDefaults(suiteName: "DictationHistoryTests-\(UUID())") ?? .standard
        let folder = FileManager.default.temporaryDirectory.appending(path: "DictationHistoryTests-\(UUID())")
        var log: HistoryLog {
            HistoryLog(url: folder.appending(path: "history.jsonl"), legacyURL: folder.appending(path: "history.json"))
        }

        @MainActor func history() -> DictationHistory {
            DictationHistory(defaults: defaults, log: log)
        }

        func remove() {
            try? FileManager.default.removeItem(at: folder)
        }
    }

    private func makeHistoryInMemory() -> DictationHistory {
        DictationHistory(defaults: UserDefaults(suiteName: "DictationHistoryTests-\(UUID())") ?? .standard, log: nil)
    }

    @Test func offByDefaultAndKeepsNothing() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.record(InsertedDictation(text: "Hello"))

        #expect(!history.isEnabled)
        #expect(history.entries.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: setup.log.url.path))
    }

    @Test func keepsEveryDictationNewestFirst() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        for number in 1...250 {
            history.record(InsertedDictation(text: "Dictation \(number)"))
        }

        #expect(history.entries.count == 250)
        #expect(history.entries.first?.text == "Dictation 250")
        #expect(setup.history().entries == history.entries)
    }

    @Test func switchingOffStopsRecordingAndKeepsWhatWasKept() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Hello"))
        history.isEnabled = false
        history.record(InsertedDictation(text: "Not kept"))

        #expect(history.entries.map(\.text) == ["Hello"])
        #expect(setup.history().entries == history.entries)
    }

    @Test func clearDeletesWhatWasKept() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Hello"))
        history.clear()

        #expect(history.entries.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: setup.log.url.path))
        #expect(setup.history().entries.isEmpty)
    }

    @Test func movesTheOldFileIntoTheLog() throws {
        let setup = Setup()
        defer { setup.remove() }
        try FileManager.default.createDirectory(at: setup.folder, withIntermediateDirectories: true)
        let old = #"""
            [{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","text":"Newer","date":786000100},
             {"id":"7F9619FF-8B86-D011-B42D-00C04FC964FF","text":"Older","date":786000000}]
            """#
        try Data(old.utf8).write(to: try #require(setup.log.legacyURL))

        let history = setup.history()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Newest"))

        #expect(history.entries.map(\.text) == ["Newest", "Newer", "Older"])
        #expect(history.entries.allSatisfy { !$0.wasCleanedUp })
        #expect(!FileManager.default.fileExists(atPath: try #require(setup.log.legacyURL).path))
        #expect(setup.history().entries == history.entries)
    }

    @Test func skipsALineCutShortAndKeepsTheNextOne() throws {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        history.record(InsertedDictation(text: "First"))
        let handle = try FileHandle(forWritingTo: setup.log.url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(#"{"id":"6F9619FF-8B86"#.utf8))
        try handle.close()

        let reopened = setup.history()
        reopened.record(InsertedDictation(text: "Second"))

        #expect(setup.history().entries.map(\.text) == ["Second", "First"])
    }

    @Test func keepsLineBreaksInsideOneEntry() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Line one\nLine two", transcript: "line one\nline two"))

        #expect(setup.history().entries == history.entries)
    }

    @Test func filtersByDateInterval() {
        let history = makeHistoryInMemory()
        history.isEnabled = true
        let day: TimeInterval = 86_400
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        history.record(InsertedDictation(text: "Before"), at: start - 1)
        history.record(InsertedDictation(text: "Inside"), at: start + day / 2)
        history.record(InsertedDictation(text: "At the end"), at: start + day)

        let interval = DateInterval(start: start, duration: day)
        #expect(history.entries(matching: "", filter: .all, in: interval).map(\.text) == ["Inside"])
        #expect(history.entries(matching: "", filter: .all, in: nil).count == 3)
    }

    @Test func keepsWhatWasSaidOnlyWhenCleanupChangedIt() {
        let history = makeHistoryInMemory()
        history.isEnabled = true
        history.record(
            InsertedDictation(text: "Hello, world.", transcript: "hello world", modeID: "email", modeName: "Email"))
        history.record(
            InsertedDictation(text: "ls -la", transcript: "ls -la", modeID: "terminal", modeName: "Terminal"))

        #expect(history.entries.map(\.transcript) == [nil, "hello world"])
        #expect(history.entries.map(\.modeName) == ["Terminal", "Email"])
    }

    @Test func searchFindsWhatWasSaidAndWhatWasInsertedIgnoringCaseAndAccents() {
        let history = makeHistoryInMemory()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Das Café öffnet um neun.", transcript: "das cafe oeffnet um neun"))
        history.record(InsertedDictation(text: "Release notes are done."))

        #expect(history.entries(matching: "CAFE", filter: .all).count == 1)
        #expect(history.entries(matching: "oeffnet", filter: .all).count == 1)
        #expect(history.entries(matching: "  release ", filter: .all).map(\.text) == ["Release notes are done."])
        #expect(history.entries(matching: "", filter: .all).count == 2)
        #expect(history.entries(matching: "nothing like this", filter: .all).isEmpty)
    }

    @Test func filtersByCleanupAndMode() {
        let history = makeHistoryInMemory()
        history.isEnabled = true
        history.record(InsertedDictation(text: "Hi, Anna.", transcript: "hi anna", modeID: "email", modeName: "Mail"))
        history.record(InsertedDictation(text: "git status", modeID: "terminal", modeName: "Terminal"))
        history.record(InsertedDictation(text: "Thanks.", transcript: "thanks", modeID: "email", modeName: "Email"))

        #expect(
            history.filters == [
                .all, .cleanedUp, .mode(id: "email", name: "Email"), .mode(id: "terminal", name: "Terminal"),
            ])
        #expect(history.entries(matching: "", filter: .cleanedUp).map(\.text) == ["Thanks.", "Hi, Anna."])
        #expect(
            history.entries(matching: "", filter: .mode(id: "terminal", name: "Terminal")).map(\.text) == ["git status"]
        )
        #expect(
            history.entries(matching: "anna", filter: .mode(id: "email", name: "Email")).map(\.text) == ["Hi, Anna."])
    }

    @Test func keepsAndFiltersByTheModelThatCleanedUp() throws {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        history.record(
            InsertedDictation(
                text: "Hi, Anna.", transcript: "hi anna", modeID: "email", modeName: "Email",
                cleanupModel: "claude-test-model"))
        history.record(InsertedDictation(text: "git status", modeID: "terminal", modeName: "Terminal"))
        history.record(
            InsertedDictation(
                text: "Thanks.", transcript: "thanks", modeID: "email", modeName: "Email", cleanupModel: "Qwen3.5 4B"))
        // Cleanup ran and found nothing to change: the model is kept all the same.
        history.record(InsertedDictation(text: "Fine.", cleanupApplied: true, cleanupModel: "Qwen3.5 4B"))

        #expect(
            history.filters == [
                .all, .cleanedUp, .model("Qwen3.5 4B"), .model("claude-test-model"),
                .mode(id: "email", name: "Email"), .mode(id: "terminal", name: "Terminal"),
            ])
        #expect(history.entries(matching: "", filter: .model("Qwen3.5 4B")).map(\.text) == ["Fine.", "Thanks."])
        #expect(history.entries(matching: "", filter: .model("claude-test-model")).map(\.text) == ["Hi, Anna."])
        // Kept in the file, so it is there after a restart.
        #expect(setup.history().entries.map(\.cleanupModel) == ["Qwen3.5 4B", "Qwen3.5 4B", nil, "claude-test-model"])
    }

    @Test func entriesKeptBeforeTheModelWasRecordedAreRead() throws {
        let line =
            #"{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","text":"Hi, Anna.","transcript":"hi anna","modeID":"email","modeName":"Email","date":786000000}"#
        let entry = try JSONDecoder().decode(HistoryEntry.self, from: Data(line.utf8))

        #expect(entry.text == "Hi, Anna.")
        #expect(entry.cleanupModel == nil)
        #expect(HistoryFilter.cleanedUp.includes(entry))
        #expect(!HistoryFilter.model("Qwen3.5 4B").includes(entry))
    }

    @Test func readsAnEntryOnceEvenIfItWasMovedTwice() throws {
        let setup = Setup()
        defer { setup.remove() }
        let legacyURL = try #require(setup.log.legacyURL)
        try FileManager.default.createDirectory(at: setup.folder, withIntermediateDirectories: true)
        let old = #"[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","text":"Hello","date":786000000}]"#
        try Data(old.utf8).write(to: legacyURL)
        _ = setup.log.read()
        try Data(old.utf8).write(to: legacyURL)

        #expect(setup.history().entries.map(\.text) == ["Hello"])
    }

    @Test func anEntryNamesTheAppAndTheWindowAndIsFoundByThem() {
        let setup = Setup()
        defer { setup.remove() }
        let history = setup.history()
        history.isEnabled = true
        let target = DictationTarget(
            bundleID: "com.example.terminal", appName: "Terminal", windowTitle: "shop - Checkout")
        history.record(InsertedDictation(text: "Run the tests.", target: target))
        history.record(InsertedDictation(text: "Something else."))

        #expect(setup.history().entries.last?.target == target)
        #expect(history.entries(matching: "checkout", filter: .all).map(\.text) == ["Run the tests."])
    }

    @Test func theTargetIsWantedOnlyWhileTextsAreKept() {
        let history = makeHistoryInMemory()
        #expect(history.keepsTarget)
        #expect(!history.wantsTarget)
        history.isEnabled = true
        #expect(history.wantsTarget)
        history.keepsTarget = false
        #expect(!history.wantsTarget)
    }

    @Test func anEntryWithoutItsTextHasNoTarget() {
        let entry = HistoryEntry(
            text: "Hello", date: .now, target: DictationTarget(appName: "Mail", windowTitle: "Offer"))
        #expect(entry.withoutText.target == nil)
    }

    @Test func aWindowTitleIsOneShortLine() {
        #expect(DictationTarget(windowTitle: " a\n b ").windowTitle == "a b")
        #expect(DictationTarget(windowTitle: " \n").windowTitle == nil)
        #expect(DictationTarget(windowTitle: String(repeating: "x", count: 500)).windowTitle?.count == 200)
    }
}
