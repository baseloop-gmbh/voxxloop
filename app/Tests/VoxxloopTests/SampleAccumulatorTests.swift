import AVFoundation
import Testing

@testable import Voxxloop

struct SampleAccumulatorTests {
    /// A stereo 48 kHz sine buffer, as a typical microphone delivers it.
    private func sineBuffer(seconds: Double, sampleRate: Double = 48_000) throws -> AVAudioPCMBuffer {
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2))
        let frames = AVAudioFrameCount(seconds * sampleRate)
        let buffer = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
        buffer.frameLength = frames
        for channel in 0..<2 {
            let data = try #require(buffer.floatChannelData?[channel])
            for frame in 0..<Int(frames) {
                data[frame] = 0.5 * sin(2 * .pi * 440 * Float(frame) / Float(sampleRate))
            }
        }
        return buffer
    }

    @Test func convertsToSixteenKilohertzMono() throws {
        let input = try sineBuffer(seconds: 0.1)
        let accumulator = try #require(SampleAccumulator(inputFormat: input.format, maxDuration: .seconds(10)))

        for _ in 0..<20 {
            accumulator.append(try sineBuffer(seconds: 0.1))
        }

        // Two seconds of audio. The resampler holds back a constant ~15 ms (about 230
        // frames) of latency, independent of the length.
        let count = accumulator.samples.count
        #expect(count > 31_500 && count <= 32_000, "count: \(count)")
        #expect(accumulator.samples.contains { abs($0) > 0.3 })
        #expect(accumulator.samples.allSatisfy { abs($0) <= 1 })
    }

    @Test func dropsAudioBeyondTheLimit() throws {
        let input = try sineBuffer(seconds: 0.5)
        let accumulator = try #require(SampleAccumulator(inputFormat: input.format, maxDuration: .milliseconds(500)))

        for _ in 0..<4 {
            accumulator.append(try sineBuffer(seconds: 0.5))
        }

        #expect(accumulator.samples.count == 8_000)
    }

    @Test func knowsUpToWhenAudioHasArrived() throws {
        let input = try sineBuffer(seconds: 0.1)
        let accumulator = try #require(SampleAccumulator(inputFormat: input.format, maxDuration: .seconds(10)))
        #expect(accumulator.capturedUntil == nil)
        #expect(accumulator.bufferCount == 0)

        // Two buffers of a tenth of a second, captured from second 100 of the host clock.
        for start in [100.0, 100.1] {
            accumulator.append(
                try sineBuffer(seconds: 0.1), at: AVAudioTime(hostTime: AVAudioTime.hostTime(forSeconds: start)))
        }

        let until = try #require(accumulator.capturedUntil)
        let first = try #require(accumulator.firstSampleTime)
        #expect(abs(until - 100.2) < 0.001)
        #expect(abs(first - 100.0) < 0.001)
        #expect(accumulator.bufferCount == 2)
    }

    @Test func aBufferWithoutATimeCountsAsCapturedUpToNow() throws {
        let input = try sineBuffer(seconds: 0.1)
        let accumulator = try #require(SampleAccumulator(inputFormat: input.format, maxDuration: .seconds(10)))
        let before = AVAudioTime.seconds(forHostTime: mach_absolute_time())

        accumulator.append(try sineBuffer(seconds: 0.1))

        let until = try #require(accumulator.capturedUntil)
        #expect(until >= before)
        #expect(until <= AVAudioTime.seconds(forHostTime: mach_absolute_time()))
    }
}
