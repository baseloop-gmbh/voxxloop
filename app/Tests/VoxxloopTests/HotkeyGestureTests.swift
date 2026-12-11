import Testing

@testable import Voxxloop

struct HotkeyGestureTests {
    private let t0 = ContinuousClock.now

    private func at(_ milliseconds: Int) -> ContinuousClock.Instant {
        t0 + .milliseconds(milliseconds)
    }

    @Test func tapStartsAndTheNextTapStops() {
        var gesture = HotkeyGesture()
        #expect(gesture.press(at: at(0), isRecording: false) == .start)
        #expect(gesture.release(at: at(120)) == nil)
        #expect(gesture.press(at: at(3_000), isRecording: true) == nil)
        #expect(gesture.release(at: at(3_100)) == .stop)
    }

    @Test func holdingIsPushToTalk() {
        var gesture = HotkeyGesture()
        #expect(gesture.press(at: at(0), isRecording: false) == .start)
        #expect(gesture.release(at: at(2_000)) == .endHold)
    }

    @Test func holdThresholdIsTheBoundary() {
        var gesture = HotkeyGesture()
        _ = gesture.press(at: at(0), isRecording: false)
        #expect(gesture.release(at: at(299)) == nil)

        _ = gesture.press(at: at(1_000), isRecording: true)
        _ = gesture.release(at: at(1_050))

        _ = gesture.press(at: at(2_000), isRecording: false)
        #expect(gesture.release(at: at(2_300)) == .endHold)
    }

    @Test func keyRepeatIsIgnored() {
        var gesture = HotkeyGesture()
        #expect(gesture.press(at: at(0), isRecording: false) == .start)
        #expect(gesture.press(at: at(500), isRecording: true) == nil)
        #expect(gesture.press(at: at(550), isRecording: true) == nil)
        #expect(gesture.release(at: at(1_000)) == .endHold)
    }

    @Test func anotherKeyWhileHeldDiscardsTheRecordingItStarted() {
        var gesture = HotkeyGesture()
        #expect(gesture.press(at: at(0), isRecording: false) == .start)
        #expect(gesture.interrupt() == .discard)
        #expect(gesture.interrupt() == nil)
        #expect(gesture.release(at: at(800)) == nil)
    }

    @Test func modifierUseDuringARecordingDoesNotStopIt() {
        var gesture = HotkeyGesture()
        _ = gesture.press(at: at(0), isRecording: false)
        _ = gesture.release(at: at(100))

        // Fn+arrow while dictating.
        #expect(gesture.press(at: at(2_000), isRecording: true) == nil)
        #expect(gesture.interrupt() == nil)
        #expect(gesture.release(at: at(2_200)) == nil)
    }

    @Test func otherKeysWithoutThePressAreIgnored() {
        var gesture = HotkeyGesture()
        #expect(gesture.interrupt() == nil)
        #expect(gesture.release(at: at(0)) == nil)
    }
}
