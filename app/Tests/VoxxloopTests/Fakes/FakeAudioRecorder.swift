@testable import Voxxloop

actor FakeAudioRecorder: AudioRecorder {
    nonisolated let levelMeter = AudioLevelMeter()
    private let samples: [Float]
    private let startError: (any Error)?
    /// How long the microphone takes to start; some take half a second.
    private let startDelay: Duration
    private var interruptionHandler: (@Sendable () -> Void)?

    private(set) var startCount = 0
    private(set) var stopCount = 0
    private(set) var cancelCount = 0
    private(set) var warmUpDevice: String?
    private(set) var startDevices: [String?] = []

    /// One second of quiet noise by default, long enough to be transcribed.
    init(
        samples: [Float] = Array(repeating: 0.01, count: 16_000), startError: (any Error)? = nil,
        startDelay: Duration = .zero
    ) {
        self.samples = samples
        self.startError = startError
        self.startDelay = startDelay
    }

    func warmUp(device: String?) async {
        warmUpDevice = device
    }

    func setInterruptionHandler(_ handler: @escaping @Sendable () -> Void) async {
        interruptionHandler = handler
    }

    /// As if the last microphone was unplugged mid-recording.
    func loseMicrophone() {
        interruptionHandler?()
    }

    func start(device: String?) async throws {
        startCount += 1
        startDevices.append(device)
        if startDelay > .zero { try await Task.sleep(for: startDelay) }
        if let startError { throw startError }
    }

    func stop() async -> [Float] {
        stopCount += 1
        return samples
    }

    func deviceName(for device: String?) async -> String? {
        device ?? "Fake Microphone"
    }

    func cancel() async {
        cancelCount += 1
    }
}
