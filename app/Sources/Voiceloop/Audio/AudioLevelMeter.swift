import Foundation
import os

/// The loudness of the most recent audio, from 0 (silence) to 1 (loud speech). Written
/// on the audio thread, read by the overlay on the main thread.
final class AudioLevelMeter: Sendable {
    /// Levels below this count as silence, levels above `loudDecibels` as full scale.
    static let silenceDecibels: Float = -55
    static let loudDecibels: Float = -15

    private let storage = OSAllocatedUnfairLock<Float>(initialState: 0)

    var level: Float {
        storage.withLock { $0 }
    }

    /// Records the RMS of one buffer of float samples.
    func record(rms: Float) {
        let level = Self.normalizedLevel(rms: rms)
        storage.withLock { $0 = level }
    }

    func reset() {
        storage.withLock { $0 = 0 }
    }

    static func normalizedLevel(rms: Float) -> Float {
        guard rms > 0 else { return 0 }
        let decibels = 20 * log10(rms)
        let level = (decibels - silenceDecibels) / (loudDecibels - silenceDecibels)
        return min(max(level, 0), 1)
    }

    /// The RMS of `count` samples starting at `samples`.
    static func rms(_ samples: UnsafePointer<Float>, count: Int) -> Float {
        guard count > 0 else { return 0 }
        var sum: Float = 0
        for index in 0..<count {
            sum += samples[index] * samples[index]
        }
        return (sum / Float(count)).squareRoot()
    }
}
