@preconcurrency import AVFoundation

/// Records the default input device with `AVAudioEngine`. Audio stays in memory.
actor AVAudioEngineRecorder: AudioRecorder {
    nonisolated let levelMeter = AudioLevelMeter()
    private let maxDuration: Duration
    private var engine: AVAudioEngine?
    private var accumulator: SampleAccumulator?

    init(maxDuration: Duration) {
        self.maxDuration = maxDuration
    }

    func start() async throws {
        try await Self.ensureMicrophoneAccess()
        stopEngine()

        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw AudioRecorderError.noInputDevice
        }
        guard
            let accumulator = SampleAccumulator(
                inputFormat: format, maxDuration: maxDuration, levelMeter: levelMeter)
        else {
            throw AudioRecorderError.engineFailed
        }

        // Small buffers keep the overlay's level display smooth (about 20 ms each).
        input.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.tapBlock(for: accumulator))
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            Log.audio.error("Engine start failed: \(error.localizedDescription, privacy: .public)")
            throw AudioRecorderError.engineFailed
        }

        self.engine = engine
        self.accumulator = accumulator
        Log.audio.info("Recording started at \(format.sampleRate, privacy: .public) Hz")
    }

    func stop() async -> [Float] {
        stopEngine()
        let samples = accumulator?.samples ?? []
        accumulator = nil
        Log.audio.info("Recording stopped, \(samples.count, privacy: .public) samples")
        return samples
    }

    func cancel() async {
        stopEngine()
        accumulator = nil
        Log.audio.info("Recording cancelled")
    }

    private func stopEngine() {
        levelMeter.reset()
        guard let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        self.engine = nil
    }

    /// Built outside the actor so the closure is not actor-isolated: the engine calls it
    /// on its own audio thread.
    private nonisolated static func tapBlock(for accumulator: SampleAccumulator) -> AVAudioNodeTapBlock {
        { @Sendable buffer, _ in accumulator.append(buffer) }
    }

    private static func ensureMicrophoneAccess() async throws {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized:
            return
        case .notDetermined:
            guard await AVCaptureDevice.requestAccess(for: .audio) else {
                throw AudioRecorderError.microphoneAccessDenied
            }
        default:
            throw AudioRecorderError.microphoneAccessDenied
        }
    }
}
