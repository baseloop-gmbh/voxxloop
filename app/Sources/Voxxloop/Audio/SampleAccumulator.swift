@preconcurrency import AVFoundation
import os

/// Converts captured buffers to 16 kHz mono float and collects them.
///
/// The audio tap calls `append(_:)` on its own thread while the recorder reads the
/// result from another, so all mutable state sits behind one lock. That is why this
/// type is `@unchecked Sendable`.
final class SampleAccumulator: @unchecked Sendable {
    static let targetSampleRate: Double = 16_000

    private struct State {
        var samples: [Float] = []
        var isFull = false
        var bufferCount = 0
        var firstSampleTime: TimeInterval?
        var capturedUntil: TimeInterval?
    }

    private let converter: AVAudioConverter
    private let outputFormat: AVAudioFormat
    private let maxSamples: Int
    private let levelMeter: AudioLevelMeter?
    private let state = OSAllocatedUnfairLock(initialState: State())

    /// - Parameters:
    ///   - inputFormat: The format the tap delivers.
    ///   - maxDuration: Audio beyond this length is dropped.
    ///   - levelMeter: Receives the loudness of every buffer, for the overlay.
    init?(inputFormat: AVAudioFormat, maxDuration: Duration, levelMeter: AudioLevelMeter? = nil) {
        guard
            let outputFormat = AVAudioFormat(
                commonFormat: .pcmFormatFloat32,
                sampleRate: Self.targetSampleRate,
                channels: 1,
                interleaved: false
            ),
            let converter = AVAudioConverter(from: inputFormat, to: outputFormat)
        else { return nil }
        converter.downmix = true
        self.converter = converter
        self.outputFormat = outputFormat
        self.maxSamples = Int(maxDuration / .seconds(1) * Self.targetSampleRate)
        self.levelMeter = levelMeter
    }

    /// Converts one captured buffer and appends it.
    /// - Parameter time: When the buffer's first sample was captured, as the tap gives
    ///   it. Without a host time the buffer counts as captured up to now.
    func append(_ buffer: AVAudioPCMBuffer, at time: AVAudioTime? = nil) {
        let duration = Double(buffer.frameLength) / buffer.format.sampleRate
        let now = AVAudioTime.seconds(forHostTime: mach_absolute_time())
        let start = time.flatMap { $0.isHostTimeValid ? AVAudioTime.seconds(forHostTime: $0.hostTime) : nil }
        let isFull = state.withLock { state in
            state.bufferCount += 1
            state.firstSampleTime = state.firstSampleTime ?? start ?? now - duration
            state.capturedUntil = start.map { $0 + duration } ?? now
            return state.isFull
        }
        guard !isFull else { return }

        let ratio = outputFormat.sampleRate / buffer.format.sampleRate
        let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1
        guard let output = AVAudioPCMBuffer(pcmFormat: outputFormat, frameCapacity: capacity) else { return }

        var delivered = false
        var error: NSError?
        let status = converter.convert(to: output, error: &error) { _, inputStatus in
            if delivered {
                inputStatus.pointee = .noDataNow
                return nil
            }
            delivered = true
            inputStatus.pointee = .haveData
            return buffer
        }
        guard status != .error, let channel = output.floatChannelData?[0] else { return }

        let frameCount = Int(output.frameLength)
        levelMeter?.record(rms: AudioLevelMeter.rms(channel, count: frameCount))
        let converted = Array(UnsafeBufferPointer(start: channel, count: frameCount))
        state.withLock { state in
            let room = maxSamples - state.samples.count
            state.samples.append(contentsOf: converted.prefix(max(room, 0)))
            state.isFull = state.samples.count >= maxSamples
        }
    }

    /// Everything collected so far.
    var samples: [Float] {
        state.withLock { $0.samples }
    }

    /// How many buffers have arrived.
    var bufferCount: Int {
        state.withLock { $0.bufferCount }
    }

    /// When the first sample was captured, in seconds of the host clock.
    var firstSampleTime: TimeInterval? {
        state.withLock { $0.firstSampleTime }
    }

    /// The end of the last buffer that arrived, in seconds of the host clock: the audio
    /// up to this moment is here.
    var capturedUntil: TimeInterval? {
        state.withLock { $0.capturedUntil }
    }
}
