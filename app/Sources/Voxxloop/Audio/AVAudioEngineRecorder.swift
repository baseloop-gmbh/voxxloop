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
        stopEngine()
        carriedSamples = []
        requestedDevice = device
        try startCapture()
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
        let samples = carriedSamples + (accumulator?.samples ?? [])
        accumulator = nil
        carriedSamples = []
        Log.audio.info("Recording stopped, \(samples.count, privacy: .public) samples")
        return samples
    }

    func cancel() async {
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
