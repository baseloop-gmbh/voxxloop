import Foundation
import Observation

/// Runs one dictation at a time through the pipeline:
/// `idle → recording → transcribing → polishing → inserting → idle`, with `cancelled`
/// and `failed` reachable from every active state. The only type that knows the whole
/// pipeline.
@MainActor
@Observable
final class DictationController {
    /// The hard limit for one recording (SPEC section 2).
    static let maxRecordingDuration: Duration = .seconds(600)

    /// Shorter recordings are not transcribed: Whisper tends to invent text for them.
    static let minimumSampleCount = 4_000  // 0.25 s at 16 kHz

    /// How long cleanup may take before the raw transcript is inserted (SPEC section 5).
    static let polishTimeout: Duration = .seconds(4)

    private(set) var state: DictationState = .idle
    private(set) var transcriberStatus: TranscriberStatus = .notPrepared
    /// The mode of the current or last dictation, chosen when recording starts.
    private(set) var mode: Mode?
    /// A sentence about the last dictation that worked with a compromise, such as
    /// "Cleanup took too long. The text is unedited." Cleared when the next one starts.
    private(set) var notice: String?
    /// Called with the text of every dictation that was inserted, for the history.
    @ObservationIgnored var onInserted: (@MainActor (String) -> Void)?

    /// The microphone loudness while recording, for the overlay.
    var levelMeter: AudioLevelMeter { recorder.levelMeter }

    @ObservationIgnored private let recorder: any AudioRecorder
    @ObservationIgnored private let transcriber: any Transcriber
    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let modeResolver: any ModeResolver
    @ObservationIgnored private let polisher: any Polisher
    @ObservationIgnored private let polishTimeout: Duration
    /// The missing API key is mentioned once per launch, not after every dictation.
    @ObservationIgnored private var hasMentionedMissingKey = false
    @ObservationIgnored private let settings: @MainActor () -> DictationSettings
    /// The settings of the current dictation, read when it starts.
    @ObservationIgnored private var active = DictationSettings()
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
        polisher: any Polisher,
        settings: @escaping @MainActor () -> DictationSettings = { DictationSettings() },
        maxRecordingDuration: Duration = DictationController.maxRecordingDuration,
        polishTimeout: Duration = DictationController.polishTimeout
    ) {
        self.recorder = recorder
        self.transcriber = transcriber
        self.inserter = inserter
        self.modeResolver = modeResolver
        self.polisher = polisher
        self.polishTimeout = polishTimeout
        self.settings = settings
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
        case .transcribing, .polishing, .inserting:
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
        active = settings()
        inserter.prepareTarget()
        notice = nil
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
            raw = try await transcriber.transcribe(
                audio, language: active.language, hints: active.vocabulary.cleanHints)
        } catch {
            guard current == session else { return }
            fail(with: error)
            return
        }
        guard current == session else { return }

        let transcript = ReplacementApplier.apply(
            active.vocabulary.replacements, to: TranscriptNormalizer.normalize(raw))
        guard !transcript.isEmpty else {
            fail(with: DictationError.nothingRecognized)
            return
        }

        let text = await polishIfWanted(transcript)
        guard current == session else { return }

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
        onInserted?(text)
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
        case .transcribing, .polishing:
            session += 1
            state = .cancelled
        case .idle, .inserting, .cancelled, .failed:
            return
        }
        Log.dictation.info("State: cancelled")
    }

    /// Cleans up the transcript if the mode asks for it and cleanup can run. Whatever
    /// goes wrong, the raw transcript comes back, with a notice saying why.
    private func polishIfWanted(_ transcript: String) async -> String {
        guard let mode, mode.polish else { return transcript }
        switch polisher.availability {
        case .disabled:
            return transcript
        case .noAPIKey:
            if !hasMentionedMissingKey {
                hasMentionedMissingKey = true
                notice = PolisherError.noAPIKey.errorDescription
            }
            return transcript
        case .ready:
            break
        }

        state = .polishing
        Log.dictation.info("State: polishing")
        let polisher = polisher
        let vocabulary = active.vocabulary.cleanHints
        do {
            let polished = try await Deadline.run(within: polishTimeout) {
                try await polisher.polish(transcript, mode: mode, vocabulary: vocabulary)
            }
            guard PolishGuard.accepts(polished, for: transcript, hasStyle: mode.hasStyle) else {
                // Most likely an answer to a dictated question: insert what was said.
                Log.cleanup.info("Cleanup output rejected by the length guard")
                return transcript
            }
            return polished
        } catch {
            // Cancelled with Escape meanwhile: nothing is inserted, so nothing to explain.
            guard state == .polishing else { return transcript }
            let reason = error is Deadline.Exceeded ? .timedOut : error as? PolisherError ?? .unusableResponse
            Log.cleanup.info("Cleanup fell back to the transcript: \(String(describing: reason), privacy: .public)")
            notice = reason.errorDescription
            return transcript
        }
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
