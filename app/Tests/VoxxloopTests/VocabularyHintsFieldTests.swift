import Testing

@testable import Voxxloop

@MainActor
struct VocabularyHintsFieldTests {
    @Test func termsAreTrimmedAndListedOnce() {
        #expect(
            VocabularyHintsField.terms([" GitHub ", "", "Claude Code", "GitHub", "  "]) == ["GitHub", "Claude Code"])
    }

    @Test func termsThatDifferInCaseBothStay() {
        #expect(VocabularyHintsField.terms(["Swift", "SWIFT"]) == ["Swift", "SWIFT"])
    }
}
