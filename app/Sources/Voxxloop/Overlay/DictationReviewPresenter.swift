import AppKit
import KeyboardShortcuts
import Observation
import SwiftUI

/// Shows the capsule and the changes card after a dictation, in a panel that
/// takes clicks, and closes them again. Follows `DictationReviewController.state`.
@MainActor
final class DictationReviewPresenter {
    /// How long the capsule stays when the changes opened with it: longer than the plain
    /// capsule, because there is something to read.
    static let changesDuration: Duration = .seconds(10)

    private let controller: DictationReviewController
    private let overlay: ClickOverlay
    private let isTaken: @MainActor (KeyboardShortcuts.Shortcut) -> Bool
    private lazy var keys = QuickActionKeyMonitor { [weak self] key in self?.pressed(key) }

    /// - Parameter isTaken: Whether the user has given this shortcut to something else in
    ///   voxxloop, which then keeps it.
    init(
        controller: DictationReviewController, target: any SelectionTarget,
        isTaken: @escaping @MainActor (KeyboardShortcuts.Shortcut) -> Bool
    ) {
        self.controller = controller
        self.isTaken = isTaken
        let overlay = ClickOverlay { target.fieldFrame }
        self.overlay = overlay
        overlay.setContent(
            DictationReviewOverlayView(controller: controller) { [weak overlay] size in
                overlay?.resize(to: size)
            })
        overlay.onOutsideClick = { [weak self] in self?.clickedOutside() }
    }

    func start() {
        observe()
    }

    private func observe() {
        withObservationTracking {
            apply(
                controller.state, buttons: controller.buttons, showsChanges: controller.showsChanges,
                keepsChangesOpen: controller.keepsChangesOpen)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func apply(
        _ state: DictationReviewState, buttons: [QuickActionButton], showsChanges: Bool, keepsChangesOpen: Bool
    ) {
        overlay.cancelTimer()
        let wanted = DictationReviewLabel.keys(for: state, buttons: buttons, showsChanges: showsChanges)
        keys.activate(wanted.filter { !isTaken($0.shortcut) })
        switch state {
        case .idle:
            overlay.hide()
        case .exchanging, .listening, .correcting, .shown:
            overlay.show()
        case .inserted, .cleaned, .spoken, .corrected:
            overlay.show()
            // A card the user opened stays until it is closed.
            if !showsChanges {
                dismiss(after: QuickActionPresenter.doneDuration)
            } else if !keepsChangesOpen {
                dismiss(after: Self.changesDuration)
            }
        case .unchanged:
            overlay.show()
            dismiss(after: buttons.isEmpty ? QuickActionPresenter.noticeDuration : QuickActionPresenter.doneDuration)
        case .notice, .failed:
            overlay.show()
            dismiss(after: QuickActionPresenter.noticeDuration)
        }
    }

    private func dismiss(after delay: Duration) {
        overlay.after(delay) { [weak self] in self?.controller.dismiss() }
    }

    private func clickedOutside() {
        switch controller.state {
        case .inserted, .cleaned, .spoken, .corrected, .shown, .unchanged, .notice, .failed:
            controller.dismiss()
        case .idle, .exchanging, .listening, .correcting:
            // An exchange or a correction in progress is not cut short by a click.
            break
        }
    }

    private func pressed(_ key: QuickActionKey) {
        switch key {
        case .undo: Task { await controller.undo() }
        case .redo: Task { await controller.redo() }
        case .changes: controller.toggleChanges()
        case .correct: Task { await controller.correct() }
        case .escape: controller.escape()
        case .again, .apply: break
        }
    }
}
