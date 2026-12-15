import Testing

@testable import Voxxloop

/// The vocabulary written into a transcript before a model on this Mac sees it (SPEC
/// section 4, Vocabulary). Only a clear match is replaced.
struct VocabularyCorrectorTests {
    private let hints = ["Worktrees", "GitHub", "Claude Code", "Entra", "SharePoint", "pnpm", "voxxloop", "Langdock"]
    /// A small dictionary in place of the system's, so the tests say what they rely on.
    private let dictionary: Set<String> = [
        "extra", "share", "point", "git", "hub", "code", "work", "trees", "entry", "cloud", "lang", "dock",
        "worktree", "sharepoints",
    ]

    private func correct(_ text: String, hints: [String]? = nil) -> String {
        VocabularyCorrector.correct(text, hints: hints ?? self.hints) { dictionary.contains($0.lowercased()) }
    }

    // MARK: Exact hits

    @Test func aTermSaidRightIsWrittenAsInTheVocabulary() {
        #expect(correct("push it to github today") == "push it to GitHub today")
        #expect(correct("das steht in sharepoint.") == "das steht in SharePoint.")
        #expect(correct("VOXXLOOP ist offen") == "voxxloop ist offen")
    }

    @Test func aTermAlreadyWrittenRightStaysAsItIs() {
        #expect(correct("GitHub and SharePoint") == "GitHub and SharePoint")
    }

    // MARK: Pairs

    @Test func aTermSaidAsTwoWordsIsJoined() {
        #expect(correct("push it to git hub today") == "push it to GitHub today")
        #expect(correct("die Share Point Seite") == "die SharePoint Seite")
    }

    @Test func aTermOfTwoWordsGetsItsSpelling() {
        #expect(correct("frag claude code danach") == "frag Claude Code danach")
        #expect(correct("frag claudecode danach") == "frag Claude Code danach")
    }

    @Test func wordsAcrossPunctuationAreNotAPair() {
        #expect(correct("that was git. hub is another word") == "that was git. hub is another word")
    }

    @Test func aPairIsNotTakenWhenOneWordAloneIsTheTerm() {
        #expect(correct("a GitHub repo") == "a GitHub repo")
        #expect(correct("in Entra ID") == "in Entra ID")
    }

    // MARK: Near misses

    @Test func aMisheardTermIsCorrected() {
        #expect(correct("die worktories aufräumen") == "die Worktrees aufräumen")
        #expect(correct("öffne mal Sharepoing") == "öffne mal SharePoint")
        #expect(correct("mit Langdok gebaut") == "mit Langdock gebaut")
    }

    @Test func punctuationAndTheRestOfTheTextAreKept() {
        #expect(correct("Erst die Worktories, dann GitHup!") == "Erst die Worktrees, dann GitHub!")
    }

    @Test func aWordTooFarFromEveryTermStays() {
        #expect(correct("die Werkstatt aufräumen") == "die Werkstatt aufräumen")
        #expect(correct("ein Punkt") == "ein Punkt")
    }

    // MARK: False friends

    @Test func aRealWordIsNotATerm() {
        // "extra" is one letter from "Entra" and still what was said.
        #expect(correct("das kostet extra") == "das kostet extra")
        #expect(correct("the entry is missing") == "the entry is missing")
    }

    @Test func anInflectedFormIsLeftAlone() {
        #expect(correct("ein neuer Worktree") == "ein neuer Worktree")
        #expect(correct("zwei SharePoints") == "zwei SharePoints")
    }

    @Test func shortWordsAndShortTermsAreNeverTouched() {
        #expect(correct("npm run dev", hints: ["pnpm", "dev", "ran"]) == "npm run dev")
        #expect(correct("ab und zu", hints: ["abc"]) == "ab und zu")
    }

    @Test func twoTermsEquallyCloseChangeNothing() {
        #expect(correct("der Kontext", hints: ["Kontexa", "Kontexo"]) == "der Kontext")
    }

    @Test func withoutVocabularyNothingChanges() {
        #expect(correct("die worktories aufräumen", hints: []) == "die worktories aufräumen")
        #expect(correct("", hints: hints) == "")
    }
}
