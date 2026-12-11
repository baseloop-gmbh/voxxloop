/// Captures the microphone into 16 kHz mono float samples.
protocol AudioRecorder: Sendable {
    /// The loudness while recording, for the overlay.
    var levelMeter: AudioLevelMeter { get }

    /// Starts capturing. Asks for microphone access the first time.
    func start() async throws
    /// Stops capturing and returns everything recorded since `start()`.
    func stop() async -> [Float]
    /// Stops capturing and discards the audio.
    func cancel() async
}
