import Foundation
import Observation

/// What follows a dictation that cleanup changed: the overlay offers to put what was said
/// in its place (Undo) and to show what cleanup changed (Changes). The last such
/// dictation is kept in memory for that, never on disk and never in the log.
@MainActor
@Observable
final class DictationReviewController {
    /// How long the app gets to take a paste back before the other text is inserted.
    static let undoDelay: Duration = .milliseconds(200)

    private(set) var state: DictationReviewState = .idle
    /// The last dictation that cleanup changed. It stays after the overlay has closed,
    /// for Show Changes in the menu.
    private(set) var dictation: InsertedDictation?
    /// Whether the card with the changes is open.
    private(set) var showsChanges = false
    /// Whether the user opened the card: it then stays until it is closed. Opened by
    /// itself, it goes with the capsule.
    private(set) var keepsChangesOpen = false

    /// Called when one version of the dictation was put in place of the other in the
    /// app, with the text that was taken out and the one that is there now.
    @ObservationIgnored var onExchanged: (@MainActor (_ old: String, _ new: String) -> Void)?

    @ObservationIgnored private let inserter: any TextInserter
    @ObservationIgnored private let target: any SelectionTarget
    @ObservationIgnored private let undoDelay: Duration
    @ObservationIgnored private let showsChangesAtOnce: @MainActor () -> Bool
    /// Increases with every exchange and every dismissal, so that a late step of an
    /// abandoned exchange is dropped.
    @ObservationIgnored private var step = 0

    /// - Parameter showsChangesAtOnce: Whether the card with the changes opens by itself
    ///   after a dictation, read from the settings each time.
    init(
        inserter: any TextInserter, target: any SelectionTarget,
        undoDelay: Duration = DictationReviewController.undoDelay,
        showsChangesAtOnce: @escaping @MainActor () -> Bool = { false }
    ) {
        self.inserter = inserter
        self.target = target
        self.undoDelay = undoDelay
        self.showsChangesAtOnce = showsChangesAtOnce
    }

    /// Whether what was said can be put in place of the cleaned-up text, and back.
    var canExchange: Bool {
        switch dictation?.insertion {
        case .pasted, .typed: true
        case .pastedInsteadOfTyped, nil: false
        }
    }

    /// Whether there is a dictation whose changes can be shown.
    var hasChanges: Bool { dictation != nil }

    /// Called with every dictation that reached the user. One that cleanup changed opens
    /// the review; one that cleanup left as it was is said to be so; any other only ends
    /// the review of the one before.
    /// - Parameter quietly: Remember the dictation without opening the overlay, because
    ///   the overlay has something else to say about it.
    func offer(_ inserted: InsertedDictation, quietly: Bool = false) {
        dismiss()
        guard inserted.wasCleanedUp else {
            dictation = nil
            if inserted.wasLeftUnchanged, !quietly {
                target.remember()
                state = .unchanged
                Log.dictation.info("Review: cleanup changed nothing")
            }
            return
        }
        dictation = inserted
        guard !quietly else { return }
        target.remember()
        state = .cleaned
        showsChanges = showsChangesAtOnce()
        Log.dictation.info("Review: offered")
    }

    /// Puts what was said in place of the cleaned-up text.
    func undo() async {
        guard state == .cleaned else { return }
        await exchange(for: .spoken)
    }

    /// Puts the cleaned-up text back.
    func redo() async {
        guard state == .spoken else { return }
        await exchange(for: .cleaned)
    }

    func toggleChanges() {
        guard state == .cleaned else { return }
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
        guard dictation != nil else { return }
        switch state {
        case .exchanging:
            return
        case .cleaned, .spoken, .shown:
            break
        case .idle, .unchanged, .notice, .failed:
            dismiss()
            state = .shown
        }
        showsChanges = true
        keepsChangesOpen = true
    }

    /// Closes the overlay. The dictation stays for Show Changes in the menu.
    func dismiss() {
        step += 1
        showsChanges = false
        keepsChangesOpen = false
        if state != .idle {
            state = .idle
            Log.dictation.info("Review: closed")
        }
    }

    /// Takes the version that is in the app out of it and inserts the other one, the way
    /// the dictation was inserted.
    private func exchange(for wanted: DictationVersion) async {
        guard canExchange, var dictation, let insertion = dictation.insertion else { return }
        let text = wanted == .spoken ? dictation.transcript : dictation.text
        let inApp = wanted == .spoken ? dictation.text : dictation.transcript
        step += 1
        let current = step
        showsChanges = false
        keepsChangesOpen = false

        // In another app, undo and paste would change something else.
        guard target.isTargetFrontmost else {
            leaveOnClipboard(text, version: wanted)
            return
        }
        state = .exchanging(for: wanted)
        Log.dictation.info("Review: exchanging for \(String(describing: wanted), privacy: .public)")
        switch insertion {
        case .pasted:
            guard target.undo() else {
                leaveOnClipboard(text, version: wanted)
                return
            }
            try? await Task.sleep(for: undoDelay)
            guard current == step else { return }
            // Still there: the app has no undo for a paste. Inserting now would leave
            // both versions in the text.
            guard !target.endsBeforeCursor(with: inApp) else {
                leaveOnClipboard(text, version: wanted)
                return
            }
        case .typed(let characters):
            guard await target.deleteBackward(characters) else {
                leaveOnClipboard(text, version: wanted)
                return
            }
            guard current == step else { return }
        case .pastedInsteadOfTyped:
            return
        }

        do {
            dictation.insertion = try await inserter.insert(text, method: dictation.method)
        } catch {
            guard current == step else { return }
            let message = (error as? any LocalizedError)?.errorDescription ?? String(localized: "Something went wrong.")
            state = .failed(message)
            Log.dictation.error("Review: insertion failed (\(String(describing: type(of: error)), privacy: .public))")
            return
        }
        // The other text is in the app now, whatever the overlay has moved on to.
        onExchanged?(inApp, text)
        guard current == step else { return }
        self.dictation = dictation
        state = wanted == .spoken ? .spoken : .cleaned
        Log.dictation.info("Review: \(String(describing: wanted), privacy: .public) text is in the app")
    }

    /// The text could not be exchanged in the app: it goes to the clipboard, and the
    /// overlay says so.
    private func leaveOnClipboard(_ text: String, version: DictationVersion) {
        inserter.leaveOnClipboard(text)
        state = .notice(
            version == .spoken
                ? String(localized: "The text could not be taken back here. What you said is on the clipboard.")
                : String(localized: "The text could not be taken back here. The cleaned-up text is on the clipboard."))
        Log.dictation.info("Review: could not exchange, text left on the clipboard")
    }
}
