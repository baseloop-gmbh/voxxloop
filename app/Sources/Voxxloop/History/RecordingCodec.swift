@preconcurrency import AVFoundation

/// Reads and writes the recordings of the dictation history: 16 kHz mono with 16 bits, in
/// Apple Lossless. The speech model gets back exactly what was saved; with AAC at 32 kbit/s
/// it made measurably more mistakes (SPEC section 7). Writing 30 s takes a few milliseconds.
enum RecordingCodec {
    /// The file is complete when this returns: `AVAudioFile` finishes it when it is
    /// released, at the end of this function.
    static func write(_ samples: [Float], to url: URL) throws {
        let file = try AVAudioFile(
            forWriting: url,
            settings: [
                AVFormatIDKey: kAudioFormatAppleLossless,
                AVSampleRateKey: SampleAccumulator.targetSampleRate,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitDepthHintKey: 16,
            ],
            commonFormat: .pcmFormatFloat32, interleaved: false)
        // In pieces, so that a recording of ten minutes is not held in memory twice.
        let pieceLength = 160_000
        guard
            let buffer = AVAudioPCMBuffer(
                pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(pieceLength)),
            let channel = buffer.floatChannelData?[0]
        else { throw CocoaError(.fileWriteUnknown) }
        var position = 0
        while position < samples.count {
            let count = min(pieceLength, samples.count - position)
            samples.withUnsafeBufferPointer { source in
                guard let base = source.baseAddress else { return }
                channel.update(from: base + position, count: count)
            }
            buffer.frameLength = AVAudioFrameCount(count)
            try file.write(from: buffer)
            position += count
        }
    }

    /// The samples as the speech model takes them.
    static func read(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url, commonFormat: .pcmFormatFloat32, interleaved: false)
        guard file.length > 0,
            let buffer = AVAudioPCMBuffer(
                pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))
        else { return [] }
        var samples: [Float] = []
        samples.reserveCapacity(Int(file.length))
        // One read may return less than the whole file.
        while file.framePosition < file.length {
            try file.read(into: buffer)
            guard buffer.frameLength > 0, let channel = buffer.floatChannelData?[0] else { break }
            samples.append(contentsOf: UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
        }
        return samples
    }

    /// How long a recording is, in seconds; `nil` if the file cannot be read.
    static func duration(of url: URL) -> Double? {
        guard let file = try? AVAudioFile(forReading: url), file.fileFormat.sampleRate > 0 else { return nil }
        return Double(file.length) / file.fileFormat.sampleRate
    }
}
