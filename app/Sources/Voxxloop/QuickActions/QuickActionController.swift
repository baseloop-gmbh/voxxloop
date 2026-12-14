import Foundation
import Observation

/// Runs one quick action at a time on the text selected in the frontmost app:
/// `idle → running → inserting → done`, or with Preview first
/// `idle → running → preview → inserting → done`. Knows the whole quick action
/// pipeline, as `DictationController` knows the dictation's.
@MainActor
@Observable
final class QuickActionController {
    /// How long Claude may take for one result.
    static let timeout: Duration = .seconds(45)
    /// How long the app gets to take a change back before the action runs again.
    static let undoDelay: Duration = .milliseconds(200)

    private(set) var state: QuickActionState = .idle
    /// The selected text and its results, while the overlay is open.
    private(set) var session: QuickActionSession?
    /// What is open above the capsule.
    private(set) var card: QuickActionCard?

    let store: QuickActionStore

    @ObservationIgnored private let rewriter: any TextRewriter
    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let contextCapture: any ContextCapture
    @ObservationIgnored private let target: any SelectionTarget
    @ObservationIgnored private let modeResolver: any ModeResolver
    @ObservationIgnored private let spokenInput: any SpokenInput
    @ObservationIgnored private let vocabulary: @MainActor () -> [String]
    @ObservationIgnored private let detectLanguage: (String, [String]) -> String?
    @ObservationIgnored private let timeout: Duration
    @ObservationIgnored private let undoDelay: Duration
    /// Increases with every step and every cancel, so that a late result of an abandoned
    /// step is dropped.
    @ObservationIgnored private var step = 0
    @ObservationIgnored private var request: Task<String, any Error>?

    init(
        store: QuickActionStore,
        rewriter: any TextRewriter,
        inserter: any TextInserter,
        contextCapture: any ContextCapture,
        target: any SelectionTarget,
        modeResolver: any ModeResolver,
        spokenInput: any SpokenInput,
        vocabulary: @escaping @MainActor () -> [String] = { [] },
        detectLanguage: @escaping (String, [String]) -> String? = LanguageDetector.language(of:among:),
        timeout: Duration = QuickActionController.timeout,
        undoDelay: Duration = QuickActionController.undoDelay
    ) {
        self.store = store
        self.rewriter = rewriter
        self.inserter = inserter
        self.contextCapture = contextCapture
        self.target = target
        self.modeResolver = modeResolver
        self.spokenInput = spokenInput
        self.vocabulary = vocabulary
        self.detectLanguage = detectLanguage
        self.timeout = timeout
        self.undoDelay = undoDelay
    }

    /// Whether the dictation key records a correction now instead of a dictation.
    var takesDictationKey: Bool { state == .preview }

    /// The other actions, for the menu of Again.
    var otherActions: [QuickAction] {
        store.actions.filter { $0.id != session?.action.id }
    }

    // MARK: Running an action

    /// Runs the action with this id, if it still exists. Called by its shortcut.
    func run(id: QuickAction.ID) async {
        guard let action = store.action(id: id) else { return }
        await run(action)
    }

    /// Runs an action on the selection of the frontmost app.
    /// - Parameter captured: The selection, if a dictation has read it already.
    func run(_ action: QuickAction, captured: CapturedContext? = nil) async {
        switch state {
        case .running, .inserting, .listening:
            return
        case .idle, .preview, .done, .undone, .notice, .failed:
            // A new action ends what the last one left open. In a preview nothing was
            // changed.
            dismiss()
        }
        switch rewriter.availability {
        case .disabled:
            fail(with: .needsClaude)
            return
        case .noAPIKey:
            fail(with: .noAPIKey)
            return
        case .ready:
            break
        }

        step += 1
        let current = step
        let start = ContinuousClock.now
        // As a dictation does: Electron apps describe their text fields only on request.
        inserter.prepareTarget()
        let context: CapturedContext
        if let captured {
            context = captured
        } else {
            context = await contextCapture.capture(ContextOptions(useSelection: true, useClipboard: false))
        }
        guard current == step else { return }
        guard let selection = context.selection else {
            state = .notice(String(localized: "Select some text first."))
            Log.quickActions.info("State: nothing selected")
            return
        }
        // A result made from part of the selection would replace all of it.
        guard !context.wasShortened else {
            fail(with: .selectionTooLong)
            return
        }
        target.remember()
        session = QuickActionSession(
            action: action, direction: direction(of: action, for: selection), original: selection,
            leading: context.selectionLeading, trailing: context.selectionTrailing)
        Log.timing("quick action key to request", since: start, logger: Log.quickActions)
        await perform(.action)
    }

    /// The action whose name was said while text was selected, if there is one.
    func action(spoken transcript: String) -> QuickAction? {
        store.action(spoken: transcript)
    }

    /// Runs the action again on the original text. After a result that is already in the
    /// app, the change is taken back first.
    func again() async {
        guard await returnToOriginal() else { return }
        await perform(.again)
    }

    /// Runs another action on the original text.
    func runOnOriginal(_ action: QuickAction) async {
        guard let original = session?.original, await returnToOriginal() else { return }
        session?.action = action
        session?.direction = direction(of: action, for: original)
        await perform(.action)
    }

    /// Records a spoken correction to the result shown; called again, stops recording.
    func refine() async {
        switch state {
        case .preview:
            guard session?.current != nil else { return }
            card = nil
            session?.message = nil
            state = .listening
            Log.quickActions.info("State: listening for a correction")
            await spokenInput.listen { [weak self] result in
                await self?.received(result)
            }
        case .listening:
            await spokenInput.finishListening()
        case .idle, .running, .inserting, .done, .undone, .notice, .failed:
            return
        }
    }

    /// Shows another version in the preview.
    func show(version index: Int) {
        guard state == .preview, var session, session.versions.indices.contains(index) else { return }
        session.shown = index
        session.action = session.versions[index].action
        session.direction = session.versions[index].direction
        self.session = session
    }

    /// Puts the version shown in the preview into the app.
    func apply() async {
        guard state == .preview else { return }
        await applyShown()
    }

    /// Closes the preview. Nothing in the app was changed.
    func discard() {
        guard state == .preview else { return }
        dismiss()
    }

    // MARK: After an action

    func undo() {
        guard case .done(let outcome) = state, outcome != .copied else { return }
        guard target.isTargetFrontmost, target.undo() else {
            fail(with: .undoFailed)
            return
        }
        card = nil
        state = .undone
        Log.quickActions.info("State: undone")
    }

    func redo() {
        guard state == .undone, let outcome = session?.outcome else { return }
        guard target.isTargetFrontmost, target.redo() else { return }
        state = .done(outcome)
        Log.quickActions.info("State: done again")
    }

    func toggleChanges() {
        guard case .done = state, session?.appliedVersion != nil else { return }
        card = card == .changes ? nil : .changes
    }

    func toggleAgainMenu() {
        switch state {
        case .preview, .done, .undone:
            card = card == .againMenu ? nil : .againMenu
        case .idle, .running, .listening, .inserting, .notice, .failed:
            return
        }
    }

    func closeCard() {
        card = nil
    }

    /// Escape: stops a running request, closes an open card, otherwise closes the overlay.
    func escape() {
        switch state {
        case .idle, .inserting:
            return
        case .listening:
            // The dictation's own Escape ends the recording; the preview stays.
            return
        case .running:
            step += 1
            request?.cancel()
            request = nil
            if let session, !session.versions.isEmpty, session.applied == nil {
                state = .preview
            } else {
                dismiss()
            }
            Log.quickActions.info("Request cancelled")
        case .preview, .done, .undone, .notice, .failed:
            if card != nil {
                card = nil
            } else {
                dismiss()
            }
        }
    }

    /// Closes the overlay and forgets the selected text and its versions.
    func dismiss() {
        step += 1
        request?.cancel()
        request = nil
        session = nil
        card = nil
        if state != .idle {
            state = .idle
            Log.quickActions.info("State: idle")
        }
    }

    /// A dictation has started and takes the overlay: what is still open here closes.
    func dictationStarted() {
        switch state {
        case .preview, .done, .undone, .notice, .failed:
            dismiss()
        case .idle, .running, .listening, .inserting:
            return
        }
    }

    // MARK: Steps

    private func direction(of action: QuickAction, for text: String) -> TranslationDirection? {
        TranslationDirection.make(for: action.languages, text: text, detect: detectLanguage)
    }

    /// Makes sure the app holds the original text again before another attempt replaces
    /// it. Returns `false` if there is nothing to run again or the change could not be
    /// taken back.
    private func returnToOriginal() async -> Bool {
        guard session != nil else { return false }
        switch state {
        case .preview, .undone:
            return true
        case .done(.copied):
            return true
        case .done:
            guard target.isTargetFrontmost, target.undo() else {
                fail(with: .undoFailed)
                return false
            }
            card = nil
            state = .undone
            try? await Task.sleep(for: undoDelay)
            return state == .undone
        case .idle, .running, .listening, .inserting, .notice, .failed:
            return false
        }
    }

    private func received(_ result: SpokenInputResult) async {
        guard state == .listening else { return }
        switch result {
        case .transcript(let correction):
            await perform(.refinement(correction))
        case .cancelled:
            state = .preview
        case .failed(let message):
            session?.message = message
            state = .preview
        }
    }

    /// Asks Claude for one more version and shows or applies it.
    private func perform(_ origin: QuickActionVersion.Origin) async {
        guard var session else { return }
        step += 1
        let current = step
        // Where a failure leads back to: an open preview keeps its versions.
        let inPreview = state == .preview || state == .listening
        session.message = nil
        self.session = session
        card = nil
        state = .running
        Log.quickActions.info("State: running (\(String(describing: origin.kind), privacy: .public))")

        var rewrite = RewriteRequest(
            action: session.action, text: session.original, direction: session.direction, vocabulary: vocabulary())
        if case .refinement(let correction) = origin {
            rewrite.previous = session.current?.text
            rewrite.correction = correction
        }
        let rewriter = rewriter
        let limit = timeout
        let task = Task { [rewrite] in
            try await Deadline.run(within: limit) { try await rewriter.rewrite(rewrite) }
        }
        request = task
        let text: String
        do {
            text = try await task.value
        } catch {
            guard current == step else { return }
            let reason = QuickActionError(error)
            Log.quickActions.info("Request failed: \(String(describing: reason), privacy: .public)")
            if inPreview {
                self.session?.message = reason.errorDescription
                state = .preview
            } else {
                fail(with: reason)
            }
            return
        }
        guard current == step else { return }
        request = nil

        session.versions.append(
            QuickActionVersion(
                id: session.versions.count + 1, action: session.action, direction: session.direction,
                origin: origin, text: text))
        session.shown = session.versions.count - 1
        self.session = session
        if inPreview || session.action.apply == .preview {
            state = .preview
            Log.quickActions.info("State: preview (\(session.versions.count, privacy: .public) versions)")
        } else {
            await applyShown()
        }
    }

    private func applyShown() async {
        guard var session, let version = session.current else { return }
        step += 1
        let current = step
        card = nil
        state = .inserting
        let start = ContinuousClock.now
        let outcome: QuickActionOutcome
        do {
            outcome = try await insert(version.text, of: session)
        } catch {
            guard current == step else { return }
            let message = (error as? any LocalizedError)?.errorDescription ?? String(localized: "Something went wrong.")
            state = .failed(message)
            Log.quickActions.error("Insertion failed (\(String(describing: type(of: error)), privacy: .public))")
            return
        }
        guard current == step else { return }
        Log.timing("quick action insertion", since: start, logger: Log.quickActions)
        session.applied = session.shown
        session.outcome = outcome
        self.session = session
        state = .done(outcome)
        Log.quickActions.info("State: done (\(String(describing: outcome), privacy: .public))")
    }

    /// Puts the result where the action says. It goes to the clipboard instead when the
    /// text cannot be edited: in a terminal, in read-only text, or when another app has
    /// come to the front meanwhile.
    private func insert(_ text: String, of session: QuickActionSession) async throws -> QuickActionOutcome {
        guard session.action.output != .copyToClipboard, target.isTargetFrontmost,
            modeResolver.automaticMode().insertion != .type
        else {
            inserter.leaveOnClipboard(text)
            return .copied
        }
        target.restoreSelection()
        switch session.action.output {
        case .replaceSelection:
            try await inserter.insertVerbatim(session.leading + text + session.trailing)
            // Still selected: the paste did not reach editable text.
            if target.isStillSelected(session.original) {
                inserter.leaveOnClipboard(text)
                return .copied
            }
            return .replaced
        case .insertAfter:
            target.moveToEndOfSelection()
            try await inserter.insertVerbatim(
                Self.textAfterSelection(text, session: session, multiline: target.isMultiline))
            return .insertedAfter
        case .copyToClipboard:
            inserter.leaveOnClipboard(text)
            return .copied
        }
    }

    /// The result as it goes behind the selection: on a line of its own in text with
    /// several lines, after a space in a single line.
    static func textAfterSelection(_ text: String, session: QuickActionSession, multiline: Bool) -> String {
        if session.trailing.contains(where: \.isNewline) {
            return text + session.trailing
        }
        let ownLine = multiline || session.original.contains(where: \.isNewline)
        return (ownLine ? "\n" : " ") + text
    }

    private func fail(with error: QuickActionError) {
        card = nil
        state = .failed(error.errorDescription ?? String(localized: "Something went wrong."))
        Log.quickActions.error("State: failed (\(String(describing: error), privacy: .public))")
    }
}

extension QuickActionVersion.Origin {
    /// For the log: what kind of attempt, without the spoken correction.
    var kind: String {
        switch self {
        case .action: "action"
        case .again: "again"
        case .refinement: "refinement"
        }
    }
}
