import Testing

@testable import Voxxloop

struct TranscriptLanguageTests {
    private let both = ["en", "de"]
    private let german = "ich wollte nur kurz sagen dass wir morgen um zehn anfangen können"

    @Test func theSpeechModelIsBelievedFirst() {
        // It wrote the transcript in that language, whatever the words look like.
        #expect(TranscriptLanguage.of("okay cool", spoken: ["de"], possible: both) == .one("de"))
        #expect(TranscriptLanguage.of(german, spoken: ["en"], possible: both) == .one("en"))
    }

    @Test func severalSpokenLanguagesAreAMix() {
        #expect(TranscriptLanguage.of(german, spoken: ["en", "de", "en"], possible: both) == .mixed(["de", "en"]))
    }

    @Test func aLanguageSetInGeneralIsTheLanguage() {
        #expect(TranscriptLanguage.of("ja", spoken: [], possible: ["de"]) == .one("de"))
    }

    @Test func otherwiseTheTextDecides() {
        #expect(TranscriptLanguage.of(german, spoken: [], possible: both) == .one("de"))
        #expect(
            TranscriptLanguage.of(
                "I think we should push the release to Friday if that is okay", spoken: [], possible: both)
                == .one("en"))
    }

    @Test func aShortTextOfUnknownLanguageHasNone() {
        #expect(TranscriptLanguage.of("ja genau", spoken: [], possible: both) == nil)
        #expect(TranscriptLanguage.of("", spoken: [""], possible: both) == nil)
    }

    @Test func theLinesForThePrompt() {
        #expect(
            TranscriptLanguage.one("de").promptLine
                == "The transcript is in German. The cleaned text must be in German.")
        #expect(
            TranscriptLanguage.mixed(["de", "en"]).promptLine
                == "The transcript mixes German and English. Keep every part in the language it was spoken in.")
    }
}
