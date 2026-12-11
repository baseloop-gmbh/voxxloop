import Foundation
import Observation

/// Runs one dictation at a time through the pipeline:
/// `idle → recording → transcribing → inserting → idle`, with `cancelled` and `failed`
/// reachable from every active state. The only type that knows the whole pipeline.
@MainActor
@Observable
final class DictationController {
    /// The hard limit for one recording (SPEC section 2).
    static let maxRecordingDuration: Duration = .seconds(600)

    /// Shorter recordings are not transcribed: Whisper tends to invent text for them.
    static let minimumSampleCount = 4_000  // 0.25 s at 16 kHz

    private(set) var state: DictationState = .idle
    private(set) var transcriberStatus: TranscriberStatus = .notPrepared
    /// The mode of the current or last dictation, chosen when recording starts.
    private(set) var mode: Mode?

    /// The microphone loudness while recording, for the overlay.
    var levelMeter: AudioLevelMeter { recorder.levelMeter }

    @ObservationIgnored private let recorder: any AudioRecorder
    @ObservationIgnored private let transcriber: any Transcriber
    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let modeResolver: any ModeResolver
    @ObservationIgnored private let language: Language?
    @ObservationIgnored private let maxRecordingDuration: Duration

    /// Increases with every new dictation and every cancel, so that late results of an
    /// abandoned dictation are dropped.
    @ObservationIgnored private var session = 0
    @ObservationIgnored private var autoStopTask: Task<Void, Never>?

    init(
        recorder: any AudioRecorder,
        transcriber: any Transcriber,
        inserter: any TextInserter,
        modeResolver: any ModeResolver,
        language: Language? = nil,
        maxRecordingDuration: Duration = DictationController.maxRecordingDuration
    ) {
        self.recorder = recorder
        self.transcriber = transcriber
        self.inserter = inserter
        self.modeResolver = modeResolver
        self.language = language
        self.maxRecordingDuration = maxRecordingDuration
    }

    /// Downloads and loads the speech model.
    func prepare() async {
        await recorder.warmUp()
        transcriberStatus = .loading
        do {
            try await transcriber.prepare { [weak self] status in
                Task { @MainActor in self?.applyProgress(status) }
            }
            transcriberStatus = .ready
        } catch {
            transcriberStatus = .failed(Self.message(for: error))
        }
    }

    /// Starts a dictation when none is running, stops the recording when one is.
    /// Ignored while a recording is being transcribed or inserted.
    func toggle() async {
        switch state {
        case .idle, .cancelled, .failed:
            await start()
        case .recording:
            await stop()
        case .transcribing, .inserting:
            break
        }
    }

    func start() async {
        guard state.isFinished else { return }
        guard transcriberStatus == .ready else {
            state = .failed(Self.message(for: DictationError.modelNotReady))
            return
        }

        session += 1
        let current = session
        let start = ContinuousClock.now
        mode = modeResolver.currentMode()
        state = .recording
        Log.dictation.info("State: recording (mode \(self.mode?.id ?? "", privacy: .public))")

        do {
            try await recorder.start()
        } catch {
            guard current == session else { return }
            fail(with: error)
            return
        }

        guard current == session, state == .recording else {
            // Cancelled while the microphone was starting.
            await recorder.cancel()
            return
        }
        Log.timing("key to recording", since: start)
        scheduleAutoStop()
    }

    func stop() async {
        guard state == .recording else { return }
        autoStopTask?.cancel()
        autoStopTask = nil

        let current = session
        state = .transcribing
        Log.dictation.info("State: transcribing")
        let audio = await recorder.stop()
        guard current == session else { return }

        guard audio.count >= Self.minimumSampleCount else {
            fail(with: DictationError.nothingRecognized)
            return
        }

        let raw: String
        do {
            raw = try await transcriber.transcribe(audio, language: language)
        } catch {
            guard current == session else { return }
            fail(with: error)
            return
        }
        guard current == session else { return }

        let text = TranscriptNormalizer.normalize(raw)
        guard !text.isEmpty else {
            fail(with: DictationError.nothingRecognized)
            return
        }

        state = .inserting
        Log.dictation.info("State: inserting \(text.count, privacy: .public) characters")
        do {
            try await inserter.insert(text, method: mode?.insertion ?? .paste)
        } catch {
            fail(with: error)
            return
        }
        state = .idle
        Log.dictation.info("State: idle")
    }

    /// Drops a recording without a trace, for a key press that turned out not to be
    /// meant for dictation (Fn used as a modifier). Unlike `cancel()`, nothing is shown.
    func discard() async {
        guard state == .recording else { return }
        autoStopTask?.cancel()
        autoStopTask = nil
        session += 1
        state = .idle
        await recorder.cancel()
        Log.dictation.info("State: idle (discarded)")
    }

    /// Cancels a recording or a running transcription. Nothing is inserted.
    func cancel() async {
        switch state {
        case .recording:
            autoStopTask?.cancel()
            autoStopTask = nil
            session += 1
            state = .cancelled
            await recorder.cancel()
        case .transcribing:
            session += 1
            state = .cancelled
        case .idle, .inserting, .cancelled, .failed:
            return
        }
        Log.dictation.info("State: cancelled")
    }

    private func scheduleAutoStop() {
        let limit = maxRecordingDuration
        autoStopTask = Task { [weak self] in
            try? await Task.sleep(for: limit)
            guard !Task.isCancelled else { return }
            Log.dictation.info("Recording limit reached")
            await self?.stop()
        }
    }

    private func applyProgress(_ status: TranscriberStatus) {
        // Progress may arrive after prepare() has finished; never step back from that.
        switch transcriberStatus {
        case .ready, .failed: return
        case .notPrepared, .downloading, .loading: break
        }
        // Download progress arrives many times a second. Whole percents are enough for
        // the menu bar and keep it from redrawing constantly.
        if case .downloading(let fraction) = status {
            let percent = (fraction * 100).rounded(.down) / 100
            guard transcriberStatus != .downloading(percent) else { return }
            transcriberStatus = .downloading(percent)
        } else {
            transcriberStatus = status
        }
    }

    private func fail(with error: any Error) {
        let message = Self.message(for: error)
        state = .failed(message)
        Log.dictation.error("State: failed (\(String(describing: type(of: error)), privacy: .public))")
    }

    private static func message(for error: any Error) -> String {
        (error as? any LocalizedError)?.errorDescription ?? String(localized: "Something went wrong.")
    }
}
