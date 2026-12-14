import Foundation

/// How long a recording goes on after the stop key.
///
/// The audio engine hands over audio in buffers of a tenth of a second, some time after
/// the microphone heard it. Stopped at the key press, the last buffer is lost, and with
/// it the end of the last word. So the recording waits for the audio up to a moment
/// shortly after the key press. Times are in seconds of the host clock.
enum RecordingTail {
    /// Kept after the key press: a last word is still fading while the key goes down.
    static let margin: TimeInterval = 0.15
    /// The longest wait, whatever the microphone does.
    static let limit: TimeInterval = 0.7
    /// How often the recorder looks whether the audio has arrived.
    static let pollInterval: Duration = .milliseconds(10)

    /// The moment up to which audio has to arrive.
    /// - Parameter inputLatency: How long the microphone says it takes to deliver what
    ///   it heard; Bluetooth microphones take longest.
    static func target(stop: TimeInterval, inputLatency: TimeInterval) -> TimeInterval {
        stop + margin + min(max(inputLatency, 0), limit - margin)
    }

    /// Whether the recording can end.
    /// - Parameter capturedUntil: The end of the last buffer that arrived, if any did.
    static func isComplete(capturedUntil: TimeInterval?, target: TimeInterval, stop: TimeInterval, now: TimeInterval)
        -> Bool
    {
        if now - stop >= limit { return true }
        guard let capturedUntil else { return false }
        return capturedUntil >= target
    }
}
