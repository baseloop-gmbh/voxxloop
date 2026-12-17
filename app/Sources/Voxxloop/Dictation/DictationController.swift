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
    /// How long writing from context, such as a reply, may take (SPEC section 5).
    static let writeTimeout: Duration = .seconds(15)

    private(set) var state: DictationState = .idle {
        didSet {
            if state != .recording { isMicrophoneLive = false }
        }
    }
    /// Whether the microphone delivers audio. Some microphones take half a second to
    /// start, so the state is `.recording` a while before this is true.
    private(set) var isMicrophoneLive = false
    private(set) var transcriberStatus: TranscriberStatus = .notPrepared
    /// The mode of the current or last dictation, chosen when recording starts.
    private(set) var mode: Mode?
    /// A sentence about the last dictation that worked with a compromise, such as
    /// "Cleanup took too long. The text is unedited." Cleared when the next one starts.
    private(set) var notice: String?
    /// Whether the current or last dictation is an instruction to write a text, started
    /// with the write shortcut.
    private(set) var isWritingFromInstruction = false
    /// What the user had selected or copied when the current dictation started, once
    /// read. Never logged or stored.
    private(set) var context: CapturedContext?
    /// Whether the current recording is a spoken correction for a quick action: it is
    /// transcribed and handed over, not cleaned up or inserted.
    private(set) var isListeningForAction = false
    /// The text of the last dictation, for Insert Last Dictation. In memory only.
    private(set) var lastText: String?
    /// Called with every dictation that was inserted or left on the clipboard, for the
    /// history.
    @ObservationIgnored var onInserted: (@MainActor (InsertedDictation) -> Void)?
    /// Asked with the transcript when text was selected during a dictation. Returns
    /// `true` if what was said is the name of a quick action, which then runs on the
    /// selection instead of the dictation (SPEC section 13).
    @ObservationIgnored var onSpokenAction: (@MainActor (String, CapturedContext) -> Bool)?
    /// Receives the result of the recording started with `listen`.
    @ObservationIgnored private var spokenReceiver: (@MainActor (SpokenInputResult) async -> Void)?

    /// The microphone loudness while recording, for the overlay.
    var levelMeter: AudioLevelMeter { recorder.levelMeter }

    @ObservationIgnored private let recorder: any AudioRecorder
    @ObservationIgnored private let transcriber: any Transcriber
    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let modeResolver: any ModeResolver
    @ObservationIgnored private let polisher: any Polisher
    @ObservationIgnored private let polishTimeout: Duration
    @ObservationIgnored private let contextCapture: any ContextCapture
    /// Reads the app and window for the history, if the user wants that.
    @ObservationIgnored private let targetReader: (any DictationTargetReader)?
    @ObservationIgnored private var targetTask: Task<DictationTarget?, Never>?
    /// Keeps the audio of dictations, if the user wants that.
    @ObservationIgnored private let recordings: (any RecordingKeeper)?
    /// The current dictation, once its audio is saved and until it is known what became
    /// of it.
    @ObservationIgnored private var unfinished: UnfinishedDictation?
    /// Whether the audio of the current dictation was not kept for lack of disk space.
    @ObservationIgnored private var isLowOnDiskSpace = false
    @ObservationIgnored private let writeTimeout: Duration
    @ObservationIgnored private var contextTask: Task<CapturedContext, Never>?
    /// Why cleanup cannot run, such as a missing API key, is said once per launch, not
    /// after every dictation.
    @ObservationIgnored private var mentionedNotices: Set<String> = []
    @ObservationIgnored private let settings: @MainActor () -> DictationSettings
    /// Whether the text of the current dictation is Claude's, and not the transcript
    /// because cleanup did not run or its result was not used.
    @ObservationIgnored private var cleanupApplied = false
    /// The settings of the current dictation, read when it starts.
    @ObservationIgnored private var active = DictationSettings()
    @ObservationIgnored private let maxRecordingDuration: Duration

    /// Increases with every new dictation and every cancel, so that late results of an
    /// abandoned dictation are dropped.
    @ObservationIgnored private var session = 0
    @ObservationIgnored private var autoStopTask: Task<Void, Never>?
    /// Increases with every model load, so that an earlier one finishing late is ignored.
    @ObservationIgnored private var modelLoad = 0

    init(
        recorder: any AudioRecorder,
        transcriber: any Transcriber,
        inserter: any TextInserter,
        modeResolver: any ModeResolver,
        polisher: any Polisher,
        contextCapture: any ContextCapture,
        targetReader: (any DictationTargetReader)? = nil,
        recordings: (any RecordingKeeper)? = nil,
        settings: @escaping @MainActor () -> DictationSettings = { DictationSettings() },
        maxRecordingDuration: Duration = DictationController.maxRecordingDuration,
        polishTimeout: Duration = DictationController.polishTimeout,
        writeTimeout: Duration = DictationController.writeTimeout
    ) {
        self.recorder = recorder
        self.transcriber = transcriber
        self.inserter = inserter
        self.modeResolver = modeResolver
        self.polisher = polisher
        self.polishTimeout = polishTimeout
        self.contextCapture = contextCapture
        self.targetReader = targetReader
        self.recordings = recordings
        self.writeTimeout = writeTimeout
        self.settings = settings
        self.maxRecordingDuration = maxRecordingDuration
    }

    /// Warms up the microphone and downloads and loads the speech model.
    func prepare() async {
        await recorder.warmUp(device: settings().microphone)
        await recorder.setInterruptionHandler { [weak self] in
            Task { @MainActor in await self?.microphoneLost() }
        }
        await loadSpeechModel()
    }

    /// Loads the speech model chosen in the settings, downloading it first if needed.
    /// Dictation waits until it is ready.
    func loadSpeechModel() async {
        modelLoad += 1
        let current = modelLoad
        let model = settings().speechModel
        transcriberStatus = .loading
        do {
            try await transcriber.prepare(model: model) { [weak self] status in
                Task { @MainActor in
                    guard self?.modelLoad == current else { return }
                    self?.applyProgress(status)
                }
            }
            guard current == modelLoad else { return }
            transcriberStatus = .ready
        } catch {
            guard current == modelLoad else { return }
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
        case .transcribing, .polishing, .writing, .inserting:
            break
        }
    }

    /// - Parameter writing: What is said is an instruction to write a text (SPEC
    ///   section 2, Writing from an instruction), not text to be inserted.
    func start(writing: Bool = false) async {
        await begin(writing: writing, receiver: nil)
    }

    /// Starts a recording whose transcript goes to `receive` instead of into the app.
    func listen(_ receive: @escaping @MainActor (SpokenInputResult) async -> Void) async {
        guard state.isFinished, transcriberStatus == .ready else {
            await receive(.failed(Self.message(for: DictationError.modelNotReady)))
            return
        }
        await begin(writing: false, receiver: receive)
    }

    private func begin(writing: Bool, receiver: (@MainActor (SpokenInputResult) async -> Void)?) async {
        guard state.isFinished else { return }
        guard transcriberStatus == .ready else {
            state = .failed(Self.message(for: DictationError.modelNotReady))
            return
        }
        var resolved: Mode?
        if receiver == nil {
            // Woken first, so that a browser reports the page the mode may depend on.
            inserter.prepareTarget()
            resolved = modeResolver.currentMode()
        }
        // Nothing is recorded that could not be used.
        if writing, let resolved {
            switch polisher.availability(in: resolved, writing: true) {
            case .ready:
                break
            case .blockedByLocalOnly:
                fail(with: DictationError.writingBlockedByLocalOnly)
                return
            case .needsAPIBackend:
                fail(with: DictationError.writingNeedsAPIBackend)
                return
            case .disabled, .noAPIKey, .modelNotDownloaded, .downloading, .appleIntelligenceUnavailable:
                fail(with: DictationError.writingNeedsClaude)
                return
            }
        }

        session += 1
        let current = session
        let start = ContinuousClock.now
        spokenReceiver = receiver
        isListeningForAction = receiver != nil
        active = settings()
        notice = nil
        context = nil
        cleanupApplied = false
        isWritingFromInstruction = writing
        unfinished = nil
        isLowOnDiskSpace = false
        // A correction is about the result shown, not about the app: no mode, no context.
        mode = resolved
        targetTask = resolved == nil ? nil : startReadingTarget()
        contextTask = resolved == nil ? nil : startContextCapture(for: current)
        prepareCleanup()
        state = .recording
        Log.dictation.info("State: recording (mode \(self.mode?.id ?? "", privacy: .public))")

        do {
            try await recorder.start(device: active.microphone)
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
        isMicrophoneLive = true
        Log.timing("key to recording", since: start)
        scheduleAutoStop()
    }

    /// The end of push-to-talk. Released before the microphone was live, the press was
    /// a tap on a slow microphone: nothing was recorded yet, so recording goes on until
    /// the next tap.
    func endHold() async {
        guard state == .recording else { return }
        guard isMicrophoneLive else {
            Log.dictation.info("Key released before the microphone started, recording goes on")
            return
        }
        await stop()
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
        // Before anything can go wrong with it.
        await saveRecording(audio, for: current)
        guard current == session else { return }
        // Read long ago, while the microphone started.
        let target = await targetTask?.value
        targetTask = nil
        guard current == session else { return }
        unfinished?.target = target

        let transcription: Transcription
        do {
            transcription = try await transcriber.transcribe(
                audio, language: active.language, hints: active.vocabulary.cleanHints)
        } catch {
            guard current == session else { return }
            unfinished?.failure = .notTranscribed
            fail(with: error, isLost: true)
            return
        }
        guard current == session else { return }

        let transcript = ReplacementApplier.apply(
            active.vocabulary.replacements, to: TranscriptNormalizer.normalize(transcription.text))
        guard !transcript.isEmpty else {
            unfinished?.failure = .nothingRecognized
            fail(with: DictationError.nothingRecognized)
            return
        }
        unfinished?.text = transcript
        unfinished?.recording.details.language = active.language?.rawValue ?? transcription.languages.first
        // Counts only, never the text: few words for much audio point to lost words.
        let seconds = Double(audio.count) / SampleAccumulator.targetSampleRate
        Log.dictation.notice(
            "Transcribed \(Self.wordCount(transcript), privacy: .public) words from \(seconds, format: .fixed(precision: 1), privacy: .public) s of audio"
        )

        if let receive = takeReceiver() {
            state = .idle
            Log.dictation.info("State: idle (correction handed over)")
            await receive(.transcript(transcript))
            return
        }
        let captured = await contextTask?.value ?? .empty
        contextTask = nil
        guard current == session else { return }
        // The name of a quick action, said with text selected, runs that action.
        if !isWritingFromInstruction, captured.selection != nil, let onSpokenAction,
            onSpokenAction(transcript, captured)
        {
            discardRecording()
            state = .idle
            context = nil
            Log.dictation.info("State: idle (quick action named)")
            return
        }

        // `nil`: writing from context failed and has already been reported.
        guard
            let result = await polishIfWanted(transcript, context: captured, spokenLanguages: transcription.languages)
        else { return }
        guard current == session else { return }
        let text = result.text
        if text != transcript {
            Log.cleanup.notice(
                "Cleanup returned \(Self.wordCount(text), privacy: .public) words for \(Self.wordCount(transcript), privacy: .public)"
            )
        }
        let method = mode?.insertion ?? .paste
        var dictation = InsertedDictation(
            text: text, transcript: transcript, modeID: mode?.id, modeName: mode?.name, method: method,
            isCleanup: result.kind == .cleaned, cleanupApplied: cleanupApplied,
            cleanupModel: cleanupApplied ? result.model : nil, target: target, recording: unfinished?.recording)
        unfinished?.text = text
        unfinished?.transcript = text == transcript ? nil : transcript
        unfinished?.cleanupModel = dictation.cleanupModel

        // A reply pasted now would overwrite the email it answers, which is still
        // selected. The user puts it where it belongs.
        if result.kind == .newText, let selection = captured.selection, contextCapture.isStillSelected(selection) {
            inserter.leaveOnClipboard(text)
            notice = String(
                localized: "The text is on the clipboard so your selection stays. Click where it goes and press ⌘V.")
            state = .idle
            Log.dictation.info("State: idle (written text left on the clipboard, selection still active)")
            lastText = text
            unfinished = nil
            onInserted?(dictation)
            return
        }

        state = .inserting
        Log.dictation.info("State: inserting \(text.count, privacy: .public) characters")
        do {
            dictation.insertion = try await inserter.insert(text, method: method)
        } catch {
            fail(with: error)
            return
        }
        state = .idle
        Log.dictation.info("State: idle")
        lastText = text
        unfinished = nil
        // Last, so that it does not take the place of a notice about the text.
        if isLowOnDiskSpace, notice == nil {
            mentionOnce(
                String(localized: "Little disk space is left, so audio is not kept. Make room in Settings > History."))
        }
        onInserted?(dictation)
    }

    /// Saves the audio before it is transcribed, if audio is kept. A spoken correction for
    /// a quick action is no dictation and is never saved.
    private func saveRecording(_ audio: [Float], for current: Int) async {
        guard let recordings, recordings.isKeepingAudio, spokenReceiver == nil else { return }
        let details = RecordingDetails(
            duration: Double(audio.count) / SampleAccumulator.targetSampleRate, speechModel: active.speechModel,
            language: active.language?.rawValue, microphone: await recorder.deviceName(for: active.microphone))
        let result = await recordings.save(audio, details: details)
        switch result {
        case .saved(let recording):
            guard current == session else {
                // Cancelled while it was written.
                recordings.discard(recording)
                return
            }
            unfinished = UnfinishedDictation(recording: recording, modeID: mode?.id, modeName: mode?.name)
        case .lowDiskSpace:
            guard current == session else { return }
            isLowOnDiskSpace = true
        case .off, .failed:
            break
        }
    }

    private func discardRecording() {
        guard let recording = unfinished?.recording else { return }
        unfinished = nil
        recordings?.discard(recording)
    }

    /// Transcribes a kept recording again and cleans it up as `mode` asks, with the
    /// settings of now. Nothing is inserted and the state of the controller does not
    /// change. What was selected at the time is not kept, so nothing is written from an
    /// instruction.
    func reprocess(_ audio: [Float], in mode: Mode) async throws -> ReprocessedDictation {
        guard transcriberStatus == .ready else { throw DictationError.modelNotReady }
        let settings = settings()
        let transcription = try await transcriber.transcribe(
            audio, language: settings.language, hints: settings.vocabulary.cleanHints)
        let transcript = ReplacementApplier.apply(
            settings.vocabulary.replacements, to: TranscriptNormalizer.normalize(transcription.text))
        guard !transcript.isEmpty else { throw DictationError.nothingRecognized }
        var result = ReprocessedDictation(
            text: transcript, transcript: transcript, modeID: mode.id, modeName: mode.name,
            speechModel: settings.speechModel,
            language: settings.language?.rawValue ?? transcription.languages.first)
        guard mode.polish else { return result }
        let availability = polisher.availability(in: mode, writing: false)
        guard availability == .ready else {
            result.notice = availability.notice
            return result
        }

        let request = PolishRequest(
            transcript: transcript, mode: mode, vocabulary: settings.vocabulary.cleanHints,
            spokenLanguages: transcription.languages,
            possibleLanguages: settings.language.map { [$0.rawValue] } ?? Language.allCases.map(\.rawValue))
        let polisher = polisher
        do {
            // Nobody waits for the text at the cursor, so it may take as long as writing.
            let polished = try await Deadline.run(within: timeout(in: mode, writing: true)) {
                try await polisher.polish(request)
            }
            guard PolishGuard.accepts(polished.text, for: transcript, hasStyle: mode.hasStyle) else {
                result.notice = String(
                    localized: "Cleanup came back much longer than what you said. The text is unedited.")
                return result
            }
            result.text = polished.text
            result.cleanupModel = polished.model
            result.notice = polished.missingModelNotice
        } catch {
            let reason = error is Deadline.Exceeded ? .timedOut : error as? PolisherError ?? .unusableResponse
            result.notice = reason.errorDescription
        }
        return result
    }

    /// Called when the text of the last dictation in the app was exchanged for another
    /// version of it, so that Insert Last Dictation inserts what is there now.
    func replaceLast(_ old: String, with text: String) {
        guard lastText == old else { return }
        lastText = text
    }

    /// Inserts the last dictated text again at the cursor, the way the frontmost app's
    /// mode inserts text.
    func insertLast() async {
        guard state.isFinished, let text = lastText else { return }
        inserter.prepareTarget()
        let method = modeResolver.automaticMode().insertion
        notice = nil
        state = .inserting
        Log.dictation.info("State: inserting the last dictation again")
        do {
            try await inserter.insert(text, method: method)
        } catch {
            fail(with: error)
            return
        }
        state = .idle
    }

    /// The microphone went away mid-recording and no other is there: what was recorded
    /// is still transcribed and inserted.
    private func microphoneLost() async {
        guard state == .recording else { return }
        notice = String(localized: "The microphone was disconnected, so the recording stopped.")
        await stop()
    }

    /// Drops a recording without a trace, for a key press that turned out not to be
    /// meant for dictation (Fn used as a modifier). Unlike `cancel()`, nothing is shown.
    func discard() async {
        guard state == .recording else { return }
        autoStopTask?.cancel()
        autoStopTask = nil
        session += 1
        state = .idle
        contextTask = nil
        context = nil
        let receive = takeReceiver()
        await recorder.cancel()
        Log.dictation.info("State: idle (discarded)")
        await receive?(.cancelled)
    }

    /// Cancels a recording or a running transcription. Nothing is inserted.
    func cancel() async {
        // A cancelled correction leaves the quick action's own overlay to say so.
        let receive = takeReceiver()
        let ended: DictationState = receive == nil ? .cancelled : .idle
        switch state {
        case .recording:
            autoStopTask?.cancel()
            autoStopTask = nil
            session += 1
            state = ended
            await recorder.cancel()
        case .transcribing, .polishing, .writing:
            session += 1
            state = ended
            discardRecording()
        case .idle, .inserting, .cancelled, .failed:
            return
        }
        contextTask?.cancel()
        contextTask = nil
        context = nil
        Log.dictation.info("State: cancelled")
        await receive?(.cancelled)
    }

    /// The receiver of a spoken correction, if this recording is one. It is called once.
    private func takeReceiver() -> (@MainActor (SpokenInputResult) async -> Void)? {
        defer {
            spokenReceiver = nil
            isListeningForAction = false
        }
        return spokenReceiver
    }

    /// Lets cleanup get ready while the user speaks: a model on this Mac is loaded by
    /// the time the recording stops.
    private func prepareCleanup() {
        guard let mode, mode.polish, polisher.availability(in: mode, writing: false) == .ready else { return }
        let polisher = polisher
        Task { await polisher.prepare(for: mode) }
    }

    /// Reads the app and window while the microphone starts. Recording does not wait for it.
    private func startReadingTarget() -> Task<DictationTarget?, Never>? {
        guard active.readsTarget, let targetReader else { return nil }
        return Task { await targetReader.target() }
    }

    /// Reads selection and clipboard while the microphone starts, only in modes whose
    /// text goes to Claude anyway. Recording does not wait for it.
    private func startContextCapture(for current: Int) -> Task<CapturedContext, Never>? {
        guard let mode, mode.polish || isWritingFromInstruction, !active.context.isOff,
            polisher.usesContext(in: mode),
            polisher.availability(in: mode, writing: isWritingFromInstruction) == .ready
        else { return nil }
        let capture = contextCapture
        let options = active.context
        return Task { [weak self] in
            let captured = await capture.capture(options)
            if let self, self.session == current, !captured.isEmpty {
                self.context = captured
            }
            return captured
        }
    }

    /// Cleans up the transcript if the mode asks for it and cleanup can run. Whatever
    /// goes wrong, the raw transcript comes back, with a notice saying why.
    private func polishIfWanted(_ transcript: String, context: CapturedContext, spokenLanguages: [String]) async
        -> PolishResult?
    {
        let unchanged = PolishResult(text: transcript)
        guard let mode, mode.polish || isWritingFromInstruction else { return unchanged }
        let availability = polisher.availability(in: mode, writing: isWritingFromInstruction)
        guard availability == .ready else {
            mention(availability)
            return unchanged
        }

        let request = PolishRequest(
            transcript: transcript, mode: mode, vocabulary: active.vocabulary.cleanHints, context: context,
            fromInstruction: isWritingFromInstruction, spokenLanguages: spokenLanguages,
            possibleLanguages: active.language.map { [$0.rawValue] } ?? Language.allCases.map(\.rawValue))
        let writing = request.isWriting
        state = writing ? .writing : .polishing
        Log.dictation.info("State: \(writing ? "writing" : "polishing", privacy: .public)")
        let polisher = polisher
        do {
            let result = try await Deadline.run(within: timeout(in: mode, writing: writing)) {
                try await polisher.polish(request)
            }
            // A reply is meant to be longer than what was said.
            guard writing || PolishGuard.accepts(result.text, for: transcript, hasStyle: mode.hasStyle) else {
                // Most likely an answer to a dictated question: insert what was said.
                Log.cleanup.info("Cleanup output rejected by the length guard")
                notice = String(
                    localized: "Cleanup came back much longer than what you said. The text is unedited.")
                return unchanged
            }
            cleanupApplied = true
            if let sentence = result.missingModelNotice { mentionOnce(sentence) }
            return result
        } catch {
            // Cancelled with Escape meanwhile: nothing is inserted, so nothing to explain.
            guard state == .polishing || state == .writing else { return unchanged }
            let reason = error is Deadline.Exceeded ? .timedOut : error as? PolisherError ?? .unusableResponse
            if writing {
                // What was said is an instruction, not text for the email: keep it for
                // the user instead of inserting it.
                Log.cleanup.info("Writing failed: \(String(describing: reason), privacy: .public)")
                inserter.leaveOnClipboard(transcript)
                unfinished?.failure = .notWritten
                fail(with: DictationError.writingFailed)
                return nil
            }
            Log.cleanup.info("Cleanup fell back to the transcript: \(String(describing: reason), privacy: .public)")
            notice = reason.errorDescription
            return unchanged
        }
    }

    /// How long cleanup or writing may take: the mode's own time, and for writing never
    /// less than the usual one.
    private func timeout(in mode: Mode, writing: Bool) -> Duration {
        let own = mode.cleanupTimeout.map { Duration.seconds($0) }
        return writing ? max(writeTimeout, own ?? .zero) : own ?? polishTimeout
    }

    /// Says why the text is as it was said. A download ends by itself, so it is said
    /// every time; everything else once per launch.
    private func mention(_ availability: PolisherAvailability) {
        guard let sentence = availability.notice else { return }
        if case .downloading = availability {
            notice = sentence
        } else {
            mentionOnce(sentence)
        }
    }

    private func mentionOnce(_ sentence: String) {
        if mentionedNotices.insert(sentence).inserted {
            notice = sentence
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

    /// - Parameter isLost: What was said is gone unless its audio was kept.
    private func fail(with error: any Error, isLost: Bool = false) {
        var message = Self.message(for: error)
        Log.dictation.error("State: failed (\(String(describing: type(of: error)), privacy: .public))")
        // A failed correction is reported in the quick action's overlay.
        if let receive = takeReceiver() {
            state = .idle
            Task { await receive(.failed(message)) }
            return
        }
        if let unfinished {
            self.unfinished = nil
            recordings?.keep(unfinished)
        } else if isLost, recordings?.takeOffer() == true {
            message += " " + String(localized: "With “Keep audio” in Settings > History you can try again next time.")
        }
        state = .failed(message)
    }

    private static func wordCount(_ text: String) -> Int {
        text.split(whereSeparator: \.isWhitespace).count
    }

    private static func message(for error: any Error) -> String {
        (error as? any LocalizedError)?.errorDescription ?? String(localized: "Something went wrong.")
    }
}
