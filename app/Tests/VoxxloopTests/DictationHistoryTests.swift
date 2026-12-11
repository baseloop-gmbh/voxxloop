import Foundation
import Testing

@testable import Voxxloop

@MainActor
struct DictationHistoryTests {
    private func makeHistory() -> (DictationHistory, UserDefaults, URL) {
        let suite = "DictationHistoryTests-\(UUID())"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        let url = FileManager.default.temporaryDirectory.appending(path: "\(suite).json")
        return (DictationHistory(defaults: defaults, file: JSONFile(url: url)), defaults, url)
    }

    @Test func offByDefaultAndKeepsNothing() {
        let (history, _, url) = makeHistory()
        history.record("Hello")
        #expect(!history.isEnabled)
        #expect(history.entries.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func keepsTheNewestFirstUpToTheLimit() {
        let (history, defaults, url) = makeHistory()
        defer { try? FileManager.default.removeItem(at: url) }
        history.isEnabled = true
        for number in 1...(DictationHistory.limit + 3) {
            history.record("Dictation \(number)")
        }

        #expect(history.entries.count == DictationHistory.limit)
        #expect(history.entries.first?.text == "Dictation \(DictationHistory.limit + 3)")
        #expect(DictationHistory(defaults: defaults, file: JSONFile(url: url)).entries == history.entries)
    }

    @Test func switchingOffDeletesWhatWasKept() {
        let (history, _, url) = makeHistory()
        history.isEnabled = true
        history.record("Hello")
        history.isEnabled = false

        #expect(history.entries.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
