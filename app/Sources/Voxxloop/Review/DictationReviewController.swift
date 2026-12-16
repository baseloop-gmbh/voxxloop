import Foundation
import Observation

/// What follows a dictation. The overlay offers to put what was said in place of what
/// cleanup made of it (Undo), to show what cleanup changed (Changes) and to say what should
/// be different (Correct): Claude then changes the text and the result takes its place in
/// the app. The last dictation is kept in memory for that, never on disk and never in the
/// log.
@MainActor
@Observable
final class DictationReviewController {
    /// How long the app gets to take a paste back before the other text is inserted.
    static let undoDelay: Duration = .milliseconds(200)

    private(set) var state: DictationReviewState = .idle
    /// The last dictation. It stays after the overlay has closed, for Show Changes in the
    /// menu.
    private(set) var dictation: InsertedDictation?
    /// Its versions in the order they were made, those that were taken back included.
    private(set) var versions: [DictationText] = []
    /// Which of them is in the app.
    private(set) var position = 0
    /// Whether the last dictation can be corrected by voice.
    private(set) var canCorrect = false
    /// Why the last correction left the text as it is.
    private(set) var message: String?
    /// Whether the card with the changes is open.
    private(set) var showsChanges = false
    /// Whether the user opened the card: it then stays until it is closed. Opened by
    /// itself, it goes with the capsule.
    private(set) var keepsChangesOpen = false

    /// Called when one version of the dictation was put in place of the other in the
    /// app, with the text that was taken out and the one that is there now.
    @ObservationIgnored var onExchanged: (@MainActor (_ old: String, _ new: DictationText) -> Void)?

    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let target: any SelectionTarget
    @ObservationIgnored private let corrector: any DictationCorrector
    @ObservationIgnored private let spokenInput: any SpokenInput
    /// The mode a dictation ran in, if it still exists.
    @ObservationIgnored private let modeWithID: @MainActor (Mode.ID) -> Mode?
    @ObservationIgnored private let vocabulary: @MainActor () -> [String]
    @ObservationIgnored private let timeout: Duration
    @ObservationIgnored private let undoDelay: Duration
    @ObservationIgnored private let showsChangesAtOnce: @MainActor () -> Bool
    /// Increases with every exchange, correction and dismissal, so that a late step of an
    /// abandoned one is dropped.
    @ObservationIgnored private var step = 0
    /// What was shown when the correction started, and is again if nothing comes of it.
    @ObservationIgnored private var resting: DictationReviewState = .idle
    @ObservationIgnored private var request: Task<PolishResult, any Error>?

    /// - Parameter showsChangesAtOnce: Whether the card with the changes opens by itself
    ///   after a dictation, read from the settings each time.
    init(
        inserter: any TextInserter, target: any SelectionTarget, corrector: any DictationCorrector,
        spokenInput: any SpokenInput, mode: @escaping @MainActor (Mode.ID) -> Mode?,
        vocabulary: @escaping @MainActor () -> [String] = { [] },
        timeout: Duration = QuickActionController.timeout,
        undoDelay: Duration = DictationReviewController.undoDelay,
        showsChangesAtOnce: @escaping @MainActor () -> Bool = { false }
    ) {
        self.inserter = inserter
        self.target = target
        self.corrector = corrector
        self.spokenInput = spokenInput
        self.modeWithID = mode
        self.vocabulary = vocabulary
        self.timeout = timeout
        self.undoDelay = undoDelay
        self.showsChangesAtOnce = showsChangesAtOnce
    }

    /// Whether another version can be put in place of the one in the app.
    var canExchange: Bool {
        switch dictation?.insertion {
        case .pasted, .typed: true
        case .pastedInsteadOfTyped, nil: false
        }
    }

    /// Whether a later version was taken back.
    var canRedo: Bool { position < versions.count - 1 }

    /// What the correction changed while its result is in the app, otherwise what cleanup
    /// changed; `nil` if there is neither.
    var changes: DictationChanges? {
        if position > 0, versions[position].version == .corrected {
            return DictationChanges(
                isCorrection: true, before: versions[position - 1].text, after: versions[position].text,
                modeName: dictation?.modeName)
        }
        return dictation.flatMap(DictationChanges.init(cleanupOf:))
    }

    /// Whether there is a dictation whose changes can be shown.
    var hasChanges: Bool { changes != nil }

    var buttons: [QuickActionButton] {
        DictationReviewLabel.buttons(
            for: state, canExchange: canExchange, canRedo: canRedo, canCorrect: canCorrect)
    }

    /// Called with every dictation that reached the user. One that cleanup changed opens
    /// the review; one that cleanup left as it was is said to be so; one without cleanup
    /// opens it only to be corrected. Any other only ends the review of the one before.
    /// - Parameter quietly: Remember the dictation without opening the overlay, because
    ///   the overlay has something else to say about it.
    func offer(_ inserted: InsertedDictation, quietly: Bool = false) {
        dismiss()
        versions = DictationText.versions(of: inserted)
        position = max(0, versions.count - 1)
        dictation = versions.isEmpty ? nil : inserted
        canCorrect = canExchange && mode(of: inserted).map(corrector.canCorrect(in:)) == true
        guard dictation != nil, !quietly else { return }

        if inserted.wasCleanedUp {
            state = .cleaned
            showsChanges = showsChangesAtOnce()
        } else if inserted.wasLeftUnchanged {
            state = .unchanged
        } else if canCorrect {
            state = .inserted
        } else {
            return
        }
        target.remember()
        Log.dictation.info("Review: offered (\(String(describing: self.state), privacy: .public))")
    }

    private func mode(of dictation: InsertedDictation) -> Mode? {
        dictation.modeID.flatMap(modeWithID)
    }

    /// Puts the version before in place of the one in the app.
    func undo() async {
        guard state == .cleaned || state == .corrected, position > 0 else { return }
        await exchange(for: position - 1)
    }

    /// Puts the version back that was taken back last.
    func redo() async {
        guard state.isResting, canRedo else { return }
        await exchange(for: position + 1)
    }

    func toggleChanges() {
        guard state == .cleaned || state == .corrected else { return }
        showsChanges.toggle()
        keepsChangesOpen = showsChanges
    }

    /// Closes the card, by its button or with Escape. Opened from the menu, there is
    /// nothing else to show.
    func closeChanges() {
        if state == .shown {
            dismiss()
        } else {
            showsChanges = false
            keepsChangesOpen = false
        }
    }

    /// Opens the changes of the last dictation again, from the menu.
    func showLast() {
        guard hasChanges else { return }
        switch state {
        case .exchanging, .listening, .correcting:
            return
        case .cleaned, .spoken, .corrected, .shown:
            break
        case .idle, .inserted, .unchanged, .notice, .failed:
            dismiss()
            state = .shown
        }
        showsChanges = true
        keepsChangesOpen = true
    }

    /// Escape: ends a correction that Claude is working on, or closes the card.
    func escape() {
        guard state == .correcting else { return closeChanges() }
        step += 1
        request?.cancel()
        request = nil
        Log.dictation.info("Review: correction cancelled")
        rest()
    }

    /// Closes the overlay and abandons a correction that is under way. The dictation stays
    /// for Show Changes in the menu.
    func dismiss() {
        step += 1
        request?.cancel()
        request = nil
        showsChanges = false
        keepsChangesOpen = false
        message = nil
        let wasListening = state == .listening
        if state != .idle {
            state = .idle
            Log.dictation.info("Review: closed")
        }
        if wasListening {
            Task { [spokenInput] in await spokenInput.cancelListening() }
        }
    }

    // MARK: Correcting

    /// Starts recording what should be different, and ends the recording when called
    /// again. The dictation key ends it too.
    func correct() async {
        if state == .listening {
            await spokenInput.finishListening()
            return
        }
        guard state.isResting, canExchange, canCorrect else { return }
        resting = state
        message = nil
        showsChanges = false
        keepsChangesOpen = false
        state = .listening
        Log.dictation.info("Review: listening for a correction")
        await spokenInput.listen { [weak self] result in
            await self?.received(result)
        }
    }

    private func received(_ result: SpokenInputResult) async {
        guard state == .listening else { return }
        switch result {
        case .transcript(let correction): await apply(correction)
        case .cancelled: rest()
        case .failed(let message): rest(message: message)
        }
    }

    /// Back to the text that is in the app, as it was before the correction.
    private func rest(message: String? = nil) {
        self.message = message
        state = resting
    }

    /// Has Claude change the text in the app and puts the result in its place.
    private func apply(_ correction: String) async {
        guard let dictation, versions.indices.contains(position), let mode = self.mode(of: dictation) else {
            rest()
            return
        }
        step += 1
        let current = step
        let inApp = versions[position].text
        state = .correcting
        Log.dictation.info("Review: correcting")

        let wanted = CorrectionRequest(
            text: inApp, transcript: dictation.transcript, correction: correction, mode: mode,
            vocabulary: vocabulary())
        let task = Task { [corrector, timeout] in
            try await Deadline.run(within: timeout) { try await corrector.correct(wanted) }
        }
        request = task
        let result: PolishResult
        do {
            result = try await task.value
        } catch {
            guard current == step else { return }
            request = nil
            let reason = QuickActionError(error)
            Log.dictation.info("Review: correction failed (\(String(describing: reason), privacy: .public))")
            rest(message: reason.errorDescription)
            return
        }
        guard current == step else { return }
        request = nil
        guard result.text != inApp else {
            rest(message: String(localized: "The correction changed nothing."))
            return
        }
        // What was taken back before is gone with a new version, as in every editor.
        versions.removeSubrange((position + 1)...)
        versions.append(DictationText(version: .corrected, text: result.text, model: result.model))
        // Speaking and waiting took a while, so the user may have gone on writing: undo
        // would then take back something else. Only asked where text is pasted: a terminal
        // draws around its text, so what is before the cursor there says little.
        guard dictation.insertion != .pasted || !target.hasMovedOn(from: inApp) else {
            leaveOnClipboard(versions[position + 1])
            return
        }
        await exchange(for: position + 1)
        if state == .corrected {
            showsChanges = showsChangesAtOnce()
        }
    }

    // MARK: Exchanging

    /// Takes the version that is in the app out of it and inserts another one, the way
    /// the dictation was inserted.
    private func exchange(for index: Int) async {
        guard canExchange, var dictation, let insertion = dictation.insertion, versions.indices.contains(index)
        else { return }
        let wanted = versions[index]
        let inApp = versions[position].text
        step += 1
        let current = step
        showsChanges = false
        keepsChangesOpen = false
        message = nil

        // In another app, undo and paste would change something else.
        guard target.isTargetFrontmost else {
            leaveOnClipboard(wanted)
            return
        }
        state = .exchanging(for: wanted.version)
        Log.dictation.info("Review: exchanging for \(String(describing: wanted.version), privacy: .public)")
        switch insertion {
        case .pasted:
            guard target.undo() else {
                leaveOnClipboard(wanted)
                return
            }
            try? await Task.sleep(for: undoDelay)
            guard current == step else { return }
            // Still there: the app has no undo for a paste. Inserting now would leave
            // both versions in the text.
            guard !target.endsBeforeCursor(with: inApp) else {
                leaveOnClipboard(wanted)
                return
            }
        case .typed(let characters):
            guard await target.deleteBackward(characters) else {
                leaveOnClipboard(wanted)
                return
            }
            guard current == step else { return }
        case .pastedInsteadOfTyped:
            return
        }

        do {
            dictation.insertion = try await inserter.insert(wanted.text, method: dictation.method)
        } catch {
            guard current == step else { return }
            let message = (error as? any LocalizedError)?.errorDescription ?? String(localized: "Something went wrong.")
            state = .failed(message)
            Log.dictation.error("Review: insertion failed (\(String(describing: type(of: error)), privacy: .public))")
            return
        }
        // The other text is in the app now, whatever the overlay has moved on to.
        onExchanged?(inApp, wanted)
        guard current == step else { return }
        self.dictation = dictation
        position = index
        state = DictationReviewState(wanted.version)
        Log.dictation.info("Review: \(String(describing: wanted.version), privacy: .public) text is in the app")
    }

    /// The text could not be exchanged in the app: it goes to the clipboard, and the
    /// overlay says so.
    private func leaveOnClipboard(_ text: DictationText) {
        inserter.leaveOnClipboard(text.text)
        let message =
            switch text.version {
            case .spoken:
                String(localized: "The text could not be taken back here. What you said is on the clipboard.")
            case .cleaned:
                String(localized: "The text could not be taken back here. The cleaned-up text is on the clipboard.")
            case .corrected:
                String(localized: "The text could not be replaced here. The corrected text is on the clipboard.")
            }
        state = .notice(message)
        Log.dictation.info("Review: could not exchange, text left on the clipboard")
    }
}
