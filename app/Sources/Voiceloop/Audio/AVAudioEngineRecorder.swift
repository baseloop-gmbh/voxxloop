@preconcurrency import AVFoundation

/// Records the default input device with `AVAudioEngine`. Audio stays in memory.
///
/// The engine is built once and kept between recordings, so a key press only has to
/// start it. It is rebuilt after the audio hardware changes.
actor AVAudioEngineRecorder: AudioRecorder {
    nonisolated let levelMeter = AudioLevelMeter()
    private let maxDuration: Duration
    private var engine: AVAudioEngine?
    private var accumulator: SampleAccumulator?
    private var configurationObserver: (any NSObjectProtocol)?

    init(maxDuration: Duration) {
        self.maxDuration = maxDuration
    }

    func warmUp() async {
        // Building the engine before access is granted could trigger the prompt at launch.
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized, engine == nil else { return }
        let start = ContinuousClock.now
        _ = makeEngine()
        Log.timing("audio warm-up", since: start, logger: Log.audio)
    }

    func start() async throws {
        try await Self.ensureMicrophoneAccess()
        stopEngine()

        let setupStart = ContinuousClock.now
        let engine = engine ?? makeEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            discardEngine()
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
        Log.timing("audio setup", since: setupStart, logger: Log.audio)

        let engineStart = ContinuousClock.now
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            discardEngine()
            Log.audio.error("Engine start failed: \(error.localizedDescription, privacy: .public)")
            throw AudioRecorderError.engineFailed
        }
        Log.timing("audio engine start", since: engineStart, logger: Log.audio)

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

    private func makeEngine() -> AVAudioEngine {
        let engine = AVAudioEngine()
        _ = engine.inputNode  // creates the input unit for the current device
        engine.prepare()
        self.engine = engine

        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: nil
        ) { [weak self] _ in
            Task { await self?.handleConfigurationChange() }
        }
        return engine
    }

    /// The input device or its format changed and the engine has stopped itself. What
    /// was captured so far is kept; the next recording builds a new engine. Continuing
    /// a recording on the new device follows in M6.
    private func handleConfigurationChange() {
        Log.audio.info("Audio configuration changed, rebuilding the engine")
        engine?.inputNode.removeTap(onBus: 0)
        discardEngine()
    }

    private func stopEngine() {
        levelMeter.reset()
        guard let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        if engine.isRunning {
            engine.stop()
        }
    }

    private func discardEngine() {
        if let configurationObserver {
            NotificationCenter.default.removeObserver(configurationObserver)
        }
        configurationObserver = nil
        engine = nil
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
