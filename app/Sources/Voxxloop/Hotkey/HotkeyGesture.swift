/// Turns presses and releases of the dictation key into actions.
///
/// - A tap starts a dictation, the next tap stops it.
/// - Holding the key longer than `holdThreshold` is push-to-talk: release ends it.
/// - Recording starts on the press, not the release, so no words are lost.
/// - Another key pressed while the key is down (Fn+arrow) means it was a modifier.
struct HotkeyGesture {
    static let holdThreshold: Duration = .milliseconds(300)

    private var pressedAt: ContinuousClock.Instant?
    /// This press started the recording, so its release may end push-to-talk.
    private var startedRecording = false
    /// This press came while recording, so its release stops it.
    private var stopsOnRelease = false
    private var interrupted = false

    /// - Parameter isRecording: Whether a dictation is recording right now.
    mutating func press(at instant: ContinuousClock.Instant, isRecording: Bool) -> HotkeyAction? {
        // Key repeat sends more presses while the key is held.
        guard pressedAt == nil else { return nil }
        pressedAt = instant
        interrupted = false
        startedRecording = !isRecording
        stopsOnRelease = isRecording
        return isRecording ? nil : .start
    }

    mutating func release(at instant: ContinuousClock.Instant) -> HotkeyAction? {
        guard let pressedAt else { return nil }
        self.pressedAt = nil
        guard !interrupted else { return nil }
        if stopsOnRelease {
            return .stop
        }
        if startedRecording, instant - pressedAt >= Self.holdThreshold {
            return .endHold
        }
        return nil
    }

    /// Another key went down while the dictation key was held.
    mutating func interrupt() -> HotkeyAction? {
        guard pressedAt != nil, !interrupted else { return nil }
        interrupted = true
        return startedRecording ? .discard : nil
    }
}
