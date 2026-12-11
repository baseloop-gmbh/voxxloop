import Testing

@testable import Voiceloop

struct TranscriptNormalizerTests {
    @Test(arguments: [
        (" Hello world.", "Hello world."),
        ("Hello world.\n", "Hello world."),
        ("Bitte  den   Build fixen.", "Bitte den Build fixen."),
        ("[BLANK_AUDIO] Hello [MUSIC] there", "Hello there"),
        ("Call foo (with bar) now.", "Call foo (with bar) now."),
    ])
    func normalizes(_ raw: String, _ expected: String) {
        #expect(TranscriptNormalizer.normalize(raw) == expected)
    }

    @Test(arguments: ["", "  \n", "[BLANK_AUDIO]", " (music) ", "*coughs*", "(Applause) *laughs*"])
    func nonSpeechBecomesEmpty(_ raw: String) {
        #expect(TranscriptNormalizer.normalize(raw).isEmpty)
    }
}
