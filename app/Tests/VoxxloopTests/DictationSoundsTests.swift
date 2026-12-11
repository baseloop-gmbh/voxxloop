import Testing

@testable import Voxxloop

struct DictationSoundsTests {
    @Test func theStartSoundWaitsForTheMicrophone() {
        #expect(DictationSounds.cue(from: .idle, live: false, to: .recording, live: false) == nil)
        #expect(DictationSounds.cue(from: .recording, live: false, to: .recording, live: true) == .start)
        #expect(DictationSounds.cue(from: .recording, live: true, to: .transcribing, live: false) == .stop)
    }

    @Test func cancellingAndTheRestStaySilent() {
        #expect(DictationSounds.cue(from: .recording, live: true, to: .recording, live: true) == nil)
        #expect(DictationSounds.cue(from: .recording, live: true, to: .cancelled, live: false) == nil)
        #expect(DictationSounds.cue(from: .recording, live: true, to: .idle, live: false) == nil)
        #expect(DictationSounds.cue(from: .transcribing, live: false, to: .polishing, live: false) == nil)
        // Stopped before the microphone ever started: there was no start sound either.
        #expect(DictationSounds.cue(from: .recording, live: false, to: .transcribing, live: false) == nil)
    }
}
