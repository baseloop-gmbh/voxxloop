@preconcurrency import AVFoundation
import AudioToolbox

/// Records the chosen input device, or the system default, with `AVAudioEngine`. Audio
/// stays in memory.
///
/// The engine is built once and kept between recordings, so a key press only has to
/// start it. It is rebuilt after the audio hardware changes. If that happens while
/// recording, the recording carries on with the device that is there now.
actor AVAudioEngineRecorder: AudioRecorder {
    nonisolated let levelMeter = AudioLevelMeter()
    private let maxDuration: Duration
    private var engine: AVAudioEngine?
    private var accumulator: SampleAccumulator?
    private var configurationObserver: (any NSObjectProtocol)?
    /// The device the current engine records from, as asked for; `nil` for the default.
    private var engineDevice: String?
    /// The device asked for in the current recording.
    private var requestedDevice: String?
    /// Audio recorded before the device changed during the current recording.
    private var carriedSamples: [Float] = []
    private var interruptionHandler: (@Sendable () -> Void)?
    /// Increases with every recording that starts or is cancelled, so that a stop that
    /// is still waiting for its tail leaves the next recording alone.
    private var generation = 0
    /// When the engine of the current recording had started, in seconds of the host
    /// clock. For the log.
    private var engineStartedAt: TimeInterval?

    init(maxDuration: Duration) {
        self.maxDuration = maxDuration
    }

    func warmUp(device: String?) async {
        // Building the engine before access is granted could trigger the prompt at launch.
        guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized, engine == nil else { return }
        let start = ContinuousClock.now
        _ = makeEngine(device: device)
        Log.timing("audio warm-up", since: start, logger: Log.audio)
    }

    func setInterruptionHandler(_ handler: @escaping @Sendable () -> Void) async {
        interruptionHandler = handler
    }

    func start(device: String?) async throws {
        try await Self.ensureMicrophoneAccess()
        generation += 1
        stopEngine()
        carriedSamples = []
        requestedDevice = device
        try startCapture()
        engineStartedAt = Self.hostTime
    }

    /// Builds the engine if needed, installs the tap and starts it.
    private func startCapture() throws {
        if engine != nil, engineDevice != requestedDevice {
            discardEngine()
        }
        let setupStart = ContinuousClock.now
        let engine = engine ?? makeEngine(device: requestedDevice)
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

        // The smallest buffers the engine gives are a tenth of a second, whatever is asked
        // for here: that is how often the overlay's level display gets a new value, and
        // how much audio is still on its way when the stop key is pressed.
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
        let current = generation
        let recording = accumulator
        let stoppedAt = Self.hostTime
        let latency = engine?.inputNode.presentationLatency ?? 0
        await waitForTail(stoppedAt: stoppedAt, inputLatency: latency)
        guard current == generation else {
            // Cancelled or started again meanwhile: the engine belongs to that now.
            return recording?.samples ?? []
        }

        stopEngine()
        let last = accumulator
        let samples = carriedSamples + (last?.samples ?? [])
        accumulator = nil
        carriedSamples = []
        logStop(samples: samples.count, last: last, stoppedAt: stoppedAt, inputLatency: latency)
        return samples
    }

    /// Lets the recording go on until the audio up to shortly after the stop key has
    /// arrived (`RecordingTail`).
    private func waitForTail(stoppedAt: TimeInterval, inputLatency: TimeInterval) async {
        let current = generation
        let target = RecordingTail.target(stop: stoppedAt, inputLatency: inputLatency)
        while current == generation, engine?.isRunning == true,
            !RecordingTail.isComplete(
                capturedUntil: accumulator?.capturedUntil, target: target, stop: stoppedAt, now: Self.hostTime)
        {
            try? await Task.sleep(for: RecordingTail.pollInterval)
        }
    }

    /// Numbers for finding lost words (issue 18): how much was recorded, how long the
    /// tail was, and whether the audio began when the engine said it had started.
    private func logStop(samples: Int, last: SampleAccumulator?, stoppedAt: TimeInterval, inputLatency: TimeInterval) {
        let seconds = Double(samples) / SampleAccumulator.targetSampleRate
        let tail = Int((Self.hostTime - stoppedAt) * 1000)
        let past = last?.capturedUntil.map { Int(($0 - stoppedAt) * 1000) }
        var lead = -1
        if let first = last?.firstSampleTime, let engineStartedAt {
            lead = Int((first - engineStartedAt) * 1000)
        }
        Log.audio.notice(
            """
            Recording stopped: \(seconds, format: .fixed(precision: 1), privacy: .public) s in \
            \(last?.bufferCount ?? 0, privacy: .public) buffers, tail \(tail, privacy: .public) ms, \
            audio until \(past ?? -1, privacy: .public) ms after the stop key, \
            input latency \(Int(inputLatency * 1000), privacy: .public) ms, \
            first sample \(lead, privacy: .public) ms after the engine start
            """)
    }

    func deviceName(for device: String?) async -> String? {
        (device.flatMap(AudioDevices.device(withUID:)) ?? AudioDevices.defaultInputDevice())?.name
    }

    private static var hostTime: TimeInterval {
        AVAudioTime.seconds(forHostTime: mach_absolute_time())
    }

    func cancel() async {
        generation += 1
        stopEngine()
        accumulator = nil
        carriedSamples = []
        Log.audio.info("Recording cancelled")
    }

    private func makeEngine(device: String?) -> AVAudioEngine {
        let engine = AVAudioEngine()
        let input = engine.inputNode  // creates the input unit for the default device
        if let device {
            Self.select(device, on: input)
        }
        engine.prepare()
        self.engine = engine
        engineDevice = device

        configurationObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: nil
        ) { [weak self] _ in
            Task { await self?.handleConfigurationChange() }
        }
        return engine
    }

    /// The input device or its format changed and the engine has stopped itself. While
    /// recording, the audio so far is kept and recording goes on with the device that is
    /// there now; only if none is left does the recording end.
    private func handleConfigurationChange() {
        Log.audio.info("Audio configuration changed, rebuilding the engine")
        engine?.inputNode.removeTap(onBus: 0)
        discardEngine()

        guard let accumulator else { return }
        carriedSamples += accumulator.samples
        self.accumulator = nil
        do {
            try startCapture()
            Log.audio.info("Recording continued on the new device")
        } catch {
            Log.audio.error("No microphone left, recording ends")
            interruptionHandler?()
        }
    }

    /// Points the input unit at a device. A device that is not connected leaves the
    /// system default in place.
    private static func select(_ uid: String, on input: AVAudioInputNode) {
        guard let device = AudioDevices.device(withUID: uid), let unit = input.audioUnit else {
            Log.audio.info("Chosen microphone not connected, using the system default")
            return
        }
        var deviceID = device.deviceID
        let status = AudioUnitSetProperty(
            unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &deviceID,
            UInt32(MemoryLayout<AudioDeviceID>.size))
        if status != noErr {
            Log.audio.error("Could not select the microphone: \(status, privacy: .public)")
        }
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
        engineDevice = nil
    }

    /// Built outside the actor so the closure is not actor-isolated: the engine calls it
    /// on its own audio thread.
    private nonisolated static func tapBlock(for accumulator: SampleAccumulator) -> AVAudioNodeTapBlock {
        { @Sendable buffer, time in accumulator.append(buffer, at: time) }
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
