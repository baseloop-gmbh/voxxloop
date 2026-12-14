import AppKit
import Observation
import SwiftUI

/// Shows the capsule and the changes card after a cleaned-up dictation, in a panel that
/// takes clicks, and closes them again. Follows `DictationReviewController.state`.
@MainActor
final class DictationReviewPresenter {
    private let controller: DictationReviewController
    private let overlay: ClickOverlay
    private lazy var keys = QuickActionKeyMonitor { [weak self] key in self?.pressed(key) }

    init(controller: DictationReviewController, target: any SelectionTarget) {
        self.controller = controller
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
            apply(controller.state, canExchange: controller.canExchange, showsChanges: controller.showsChanges)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func apply(_ state: DictationReviewState, canExchange: Bool, showsChanges: Bool) {
        overlay.cancelTimer()
        keys.activate(DictationReviewLabel.keys(for: state, canExchange: canExchange, showsChanges: showsChanges))
        switch state {
        case .idle:
            overlay.hide()
        case .exchanging, .shown:
            overlay.show()
        case .cleaned, .spoken:
            overlay.show()
            // An open card stays until it is closed.
            if !showsChanges {
                dismiss(after: QuickActionPresenter.doneDuration)
            }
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
        case .cleaned, .spoken, .shown, .notice, .failed:
            controller.dismiss()
        case .idle, .exchanging:
            // An exchange in progress is not cut short by a click.
            break
        }
    }

    private func pressed(_ key: QuickActionKey) {
        switch key {
        case .undo: Task { await controller.undo() }
        case .redo: Task { await controller.redo() }
        case .changes: controller.toggleChanges()
        case .escape: controller.closeChanges()
        case .again, .apply: break
        }
    }
}
