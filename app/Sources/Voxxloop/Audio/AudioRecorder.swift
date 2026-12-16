/// Captures the microphone into 16 kHz mono float samples.
protocol AudioRecorder: Sendable {
    /// The loudness while recording, for the overlay.
    var levelMeter: AudioLevelMeter { get }

    /// Prepares the audio hardware ahead of the first recording, so that starting one is
    /// fast. Does nothing until microphone access has been granted.
    /// - Parameter device: The UID of the device to record from; `nil` for the system
    ///   default, and also when that device is not connected.
    func warmUp(device: String?) async
    /// Starts capturing. Asks for microphone access the first time.
    func start(device: String?) async throws
    /// Called when a recording had to end because no microphone is left, for example
    /// after the only one was unplugged. A change to another device does not end it.
    func setInterruptionHandler(_ handler: @escaping @Sendable () -> Void) async
    /// Stops capturing and returns everything recorded since `start()`.
    func stop() async -> [Float]
    /// The name of the microphone a recording uses with this choice: the chosen device, or
    /// the system default if none is chosen or it is not connected.
    func deviceName(for device: String?) async -> String?
    /// Stops capturing and discards the audio.
    func cancel() async
}
