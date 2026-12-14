import Testing

@testable import Voxxloop

struct RecordingTailTests {
    @Test func waitsForTheAudioUpToShortlyAfterTheKeyPress() {
        let target = RecordingTail.target(stop: 50, inputLatency: 0)
        #expect(abs(target - 50.15) < 0.0001)

        // The last buffer ended before the key press: the end of the word is still on
        // its way.
        #expect(!RecordingTail.isComplete(capturedUntil: 49.96, target: target, stop: 50, now: 50.01))
        #expect(!RecordingTail.isComplete(capturedUntil: 50.06, target: target, stop: 50, now: 50.1))
        #expect(RecordingTail.isComplete(capturedUntil: 50.16, target: target, stop: 50, now: 50.2))
    }

    @Test func aSlowMicrophoneGetsMoreTime() {
        // A Bluetooth microphone that delivers 200 ms late.
        let target = RecordingTail.target(stop: 50, inputLatency: 0.2)
        #expect(abs(target - 50.35) < 0.0001)
        #expect(!RecordingTail.isComplete(capturedUntil: 50.2, target: target, stop: 50, now: 50.3))
    }

    @Test func neverWaitsLongerThanTheLimit() {
        // No buffer at all, or a microphone that claims seconds of latency.
        #expect(!RecordingTail.isComplete(capturedUntil: nil, target: 50.15, stop: 50, now: 50.5))
        #expect(RecordingTail.isComplete(capturedUntil: nil, target: 50.15, stop: 50, now: 50.7))
        let target = RecordingTail.target(stop: 50, inputLatency: 5)
        #expect(target <= 50 + RecordingTail.limit)
        #expect(RecordingTail.isComplete(capturedUntil: 50.1, target: target, stop: 50, now: 50.71))
    }

    @Test func aNegativeLatencyIsIgnored() {
        #expect(RecordingTail.target(stop: 50, inputLatency: -1) == 50 + RecordingTail.margin)
    }
}
