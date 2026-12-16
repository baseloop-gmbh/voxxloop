import AppKit
import Observation
import SwiftUI

/// Shows the capsule and the cards of a quick action in a panel that takes clicks, and
/// closes them again. Follows `QuickActionController.state`.
@MainActor
final class QuickActionPresenter {
    /// How long the capsule with its buttons stays after an action.
    static let doneDuration: Duration = .seconds(6)
    /// Long enough to read a one-sentence notice.
    static let noticeDuration: Duration = .milliseconds(2_500)

    private let controller: QuickActionController
    private let overlay: ClickOverlay
    private lazy var keys = QuickActionKeyMonitor { [weak self] key in self?.pressed(key) }

    init(controller: QuickActionController, target: any SelectionTarget) {
        self.controller = controller
        let overlay = ClickOverlay { target.fieldFrame }
        self.overlay = overlay
        overlay.setContent(
            QuickActionOverlayView(controller: controller) { [weak overlay] size in
                overlay?.resize(to: size)
            })
        overlay.onOutsideClick = { [weak self] in self?.clickedOutside() }
    }

    func start() {
        observe()
    }

    private func observe() {
        withObservationTracking {
            apply(controller.state, card: controller.card)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func apply(_ state: QuickActionState, card: QuickActionCard?) {
        overlay.cancelTimer()
        keys.activate(QuickActionKey.keys(for: state, card: card))
        switch state {
        case .idle:
            overlay.hide()
        case .choosing, .running, .preview, .listening, .inserting:
            overlay.show()
        case .done, .undone:
            overlay.show()
            // An open card stays until it is closed.
            if card == nil {
                dismiss(after: Self.doneDuration)
            }
        case .notice, .failed:
            overlay.show()
            dismiss(after: Self.noticeDuration)
        }
    }

    private func dismiss(after delay: Duration) {
        overlay.after(delay) { [weak self] in self?.controller.dismiss() }
    }

    private func clickedOutside() {
        switch controller.state {
        case .choosing, .preview, .done, .undone, .notice, .failed:
            controller.dismiss()
        case .idle, .running, .listening, .inserting:
            // Work in progress is not thrown away by a click.
            break
        }
    }

    private func pressed(_ key: QuickActionKey) {
        switch key {
        case .undo: controller.undo()
        case .redo: controller.redo()
        case .again: Task { await controller.again() }
        case .changes: controller.toggleChanges()
        case .apply: Task { await controller.apply() }
        case .escape: controller.escape()
        case .correct: break
        }
    }
}
