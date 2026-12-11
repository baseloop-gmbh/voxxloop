import Testing

@testable import Voxxloop

struct DictationSoundsTests {
    @Test func soundsMarkTheStartAndTheEndOfARecording() {
        #expect(DictationSounds.cue(from: .idle, to: .recording) == .start)
        #expect(DictationSounds.cue(from: .failed("x"), to: .recording) == .start)
        #expect(DictationSounds.cue(from: .recording, to: .transcribing) == .stop)
    }

    @Test func cancellingAndTheRestStaySilent() {
        #expect(DictationSounds.cue(from: .recording, to: .recording) == nil)
        #expect(DictationSounds.cue(from: .recording, to: .cancelled) == nil)
        #expect(DictationSounds.cue(from: .recording, to: .idle) == nil)
        #expect(DictationSounds.cue(from: .transcribing, to: .polishing) == nil)
        #expect(DictationSounds.cue(from: .inserting, to: .idle) == nil)
    }
}
