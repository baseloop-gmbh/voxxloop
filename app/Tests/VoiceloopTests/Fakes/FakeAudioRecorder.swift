@testable import Voiceloop

actor FakeAudioRecorder: AudioRecorder {
    nonisolated let levelMeter = AudioLevelMeter()
    private let samples: [Float]
    private let startError: (any Error)?

    private(set) var startCount = 0
    private(set) var stopCount = 0
    private(set) var cancelCount = 0

    /// One second of quiet noise by default, long enough to be transcribed.
    init(samples: [Float] = Array(repeating: 0.01, count: 16_000), startError: (any Error)? = nil) {
        self.samples = samples
        self.startError = startError
    }

    func warmUp() async {}

    func start() async throws {
        startCount += 1
        if let startError { throw startError }
    }

    func stop() async -> [Float] {
        stopCount += 1
        return samples
    }

    func cancel() async {
        cancelCount += 1
    }
}
