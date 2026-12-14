import Testing

@testable import Voxxloop

struct TranslationDirectionTests {
    @Test func theOtherOfTwoLanguagesIsTheTarget() {
        let direction = TranslationDirection.make(for: ["de", "en"], text: "x") { _, _ in "en" }
        #expect(direction == TranslationDirection(source: "en", target: "de", languages: ["de", "en"]))
        #expect(direction?.label == "English → Deutsch")
    }

    @Test func anUndetectedLanguageLeavesTheDirectionOpen() {
        let direction = TranslationDirection.make(for: ["de", "en"], text: "x") { _, _ in nil }
        #expect(direction == TranslationDirection(source: nil, target: nil, languages: ["de", "en"]))
        #expect(direction?.label == "Deutsch ⇄ English")
    }

    @Test func aLanguageThatIsNotOneOfTheTwoIsNotBelieved() {
        let direction = TranslationDirection.make(for: ["de", "en"], text: "x") { _, _ in "fr" }
        #expect(direction?.target == nil)
    }

    @Test func oneLanguageIsAFixedTarget() {
        let direction = TranslationDirection.make(for: ["fr"], text: "x") { _, _ in "de" }
        #expect(direction == TranslationDirection(source: nil, target: "fr", languages: ["fr"]))
        #expect(direction?.label == "→ Français")
    }

    @Test func noLanguagesMeansNoTranslation() {
        #expect(TranslationDirection.make(for: [], text: "x") { _, _ in "de" } == nil)
    }

    @Test func germanAndEnglishAreToldApartOnThisMac() {
        let german = "Bitte schick mir die Unterlagen bis Freitag, dann schaue ich sie mir am Wochenende an."
        let english = "Please send me the documents by Friday, then I will look at them over the weekend."
        #expect(LanguageDetector.language(of: german, among: ["de", "en"]) == "de")
        #expect(LanguageDetector.language(of: english, among: ["de", "en"]) == "en")
    }

    @Test func everyOfferedLanguageHasAName() {
        for language in TextLanguage.all {
            #expect(language.name != language.code, "\(language.code) has no name")
            #expect(language.englishName != language.code, "\(language.code) has no English name")
        }
        #expect(TextLanguage.name(for: "de") == "Deutsch")
        #expect(TextLanguage(code: "de").englishName == "German")
    }
}
