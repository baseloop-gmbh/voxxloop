import Foundation
import Testing

@testable import Voxxloop

struct VocabularyTests {
    private func apply(_ pairs: [(String, String)], to text: String) -> String {
        ReplacementApplier.apply(pairs.map { Replacement(spoken: $0.0, written: $0.1) }, to: text)
    }

    @Test func replacesWholeWordsIgnoringCase() {
        #expect(apply([("pnp", "PnP")], to: "Install PNP and pnp.") == "Install PnP and PnP.")
        #expect(apply([("pnp", "PnP")], to: "pnpm stays") == "pnpm stays")
    }

    @Test func longerSpokenFormsWin() {
        let pairs = [("power shell", "PowerShell"), ("pnp power shell", "PnP PowerShell")]
        #expect(apply(pairs, to: "use pnp power shell") == "use PnP PowerShell")
    }

    @Test func specialCharactersAreLiteral() {
        #expect(apply([("dot env", ".env"), ("c++", "C++")], to: "the dot env file in c++") == "the .env file in C++")
        #expect(apply([("dollar", "$1")], to: "one dollar") == "one $1")
    }

    @Test func emptyEntriesAreIgnored() {
        #expect(apply([(" ", "x")], to: "a b") == "a b")
    }

    @Test func hintsAreTrimmedAndDeduplicated() {
        let vocabulary = Vocabulary(hints: [" SharePoint", "", "sharepoint", "pnpm "], replacements: [])
        #expect(vocabulary.cleanHints == ["SharePoint", "pnpm"])
    }

    @Test @MainActor func vocabularySurvivesARestart() {
        let url = FileManager.default.temporaryDirectory.appending(path: "vocabulary-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }

        let store = VocabularyStore(file: JSONFile(url: url))
        #expect(store.vocabulary == .starter)
        store.vocabulary.replacements = [Replacement(spoken: "sharepoint", written: "SharePoint")]

        #expect(VocabularyStore(file: JSONFile(url: url)).vocabulary.replacements.map(\.written) == ["SharePoint"])
    }
}
