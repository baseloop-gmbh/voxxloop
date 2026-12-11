import Foundation
import Testing

@testable import Voiceloop

struct OverlayTests {
    @Test(arguments: [
        (DictationState.idle, OverlayPhase.hidden),
        (.recording, .listening),
        (.transcribing, .processing),
        (.inserting, .processing),
        (.cancelled, .hidden),
        (.failed("x"), .failed),
    ])
    func phaseFollowsTheDictationState(_ state: DictationState, _ phase: OverlayPhase) {
        #expect(OverlayPhase(state) == phase)
    }

    @Test func levelIsZeroForSilenceAndOneForLoudSpeech() {
        #expect(AudioLevelMeter.normalizedLevel(rms: 0) == 0)
        #expect(AudioLevelMeter.normalizedLevel(rms: 0.0001) == 0)  // -80 dB
        #expect(AudioLevelMeter.normalizedLevel(rms: 0.5) == 1)  // -6 dB
        let middle = AudioLevelMeter.normalizedLevel(rms: 0.01)  // -40 dB
        #expect(middle > 0.3 && middle < 0.45)
    }

    @Test func meterComputesRMS() {
        let samples: [Float] = [0.5, -0.5, 0.5, -0.5]
        let rms = samples.withUnsafeBufferPointer { buffer in
            AudioLevelMeter.rms(buffer.baseAddress!, count: buffer.count)
        }
        #expect(abs(rms - 0.5) < 0.0001)
    }

    @Test func smootherRisesFastAndFallsSlowly() {
        let smoother = LevelSmoother(attack: 0.05, release: 0.35)
        let start = Date(timeIntervalSinceReferenceDate: 0)
        _ = smoother.next(target: 0, at: start)

        let risen = smoother.next(target: 1, at: start.addingTimeInterval(0.1))
        #expect(risen > 0.8)

        let fallen = smoother.next(target: 0, at: start.addingTimeInterval(0.2))
        #expect(fallen > 0.5)
    }
}
