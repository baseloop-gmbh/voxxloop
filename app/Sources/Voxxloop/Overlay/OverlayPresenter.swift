import AppKit
import Observation
import SwiftUI

/// Shows the glow along the bottom of the screen while a dictation or a quick action
/// runs, and hides it afterwards. Follows `DictationController.state` and `mode`, and
/// `QuickActionController.state`, and `DictationReviewController.state` for a correction.
@MainActor
final class OverlayPresenter {
    /// Height of the band the glow is drawn in. Taller than the glow itself, so it has
    /// room to fade out.
    static let height: CGFloat = 240
    /// Long enough to read a one-sentence notice.
    static let failureDuration: Duration = .milliseconds(2_500)
    /// For a failure that also says what to do about it.
    static let longFailureDuration: Duration = .seconds(6)
    static let cancelledDuration: Duration = .milliseconds(700)

    private let controller: DictationController
    private let quickActions: QuickActionController
    private let review: DictationReviewController
    private let model: OverlayModel
    private let panel = OverlayPanel()
    private var hideTask: Task<Void, Never>?
    /// The dictation state at the last change, to tell a dictation that just ended from
    /// one that ended a while ago.
    private var lastState: DictationState = .idle
    /// Increases with every show and hide, so a finished fade-out never hides an
    /// overlay that was shown again meanwhile.
    private var generation = 0

    init(controller: DictationController, quickActions: QuickActionController, review: DictationReviewController) {
        self.controller = controller
        self.review = review
        self.quickActions = quickActions
        self.model = OverlayModel(levelMeter: controller.levelMeter)
        panel.contentView = NSHostingView(rootView: OverlayView(model: model))
    }

    func start() {
        observe()
    }

    private func observe() {
        withObservationTracking {
            // A spoken correction belongs to the quick action or the review, which have their
            // own capsule.
            let label =
                controller.isListeningForAction
                ? nil
                : OverlayLabel.text(
                    for: controller.state, mode: controller.mode, notice: controller.notice,
                    context: controller.context, writing: controller.isWritingFromInstruction,
                    offersActions: !quickActions.store.actions.isEmpty)
            // Only one of the two is open at a time.
            let quickAction = OverlayPhase(quickActions.state)
            let correction = OverlayPhase(review.state)
            apply(
                controller.state, label: label, hasNotice: controller.notice != nil,
                quickAction: quickAction == .hidden ? correction : quickAction)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    /// - Parameter quickAction: The glow a quick action or the correction of a dictation asks for. A dictation's own state
    ///   comes first; a quick action shows while no dictation runs.
    private func apply(_ state: DictationState, label: String?, hasNotice: Bool, quickAction: OverlayPhase) {
        hideTask?.cancel()
        hideTask = nil
        let shown = Self.dictationToShow(state, after: lastState)
        // A notice belongs to the dictation that just ended, not to a later quick action.
        let hasNotice = hasNotice && state != lastState
        lastState = state
        model.label = shown == .idle && (!hasNotice || quickAction != .hidden) ? nil : label

        switch shown {
        case .idle where quickAction != .hidden:
            show(quickAction)
        case .idle where hasNotice && panel.isVisible:
            // Inserted, but with a compromise worth a sentence.
            hide(after: Self.failureDuration)
        case .idle:
            fadeOut()
        case .cancelled:
            // The glow stays as it was and fades out with the label.
            hide(after: Self.cancelledDuration)
        case .failed(let message):
            show(.failed)
            hide(after: Self.duration(of: message))
        case .recording, .transcribing, .polishing, .writing, .inserting:
            show(OverlayPhase(state))
        }
    }

    /// What the overlay shows of the dictation. A dictation that failed or was cancelled
    /// keeps that state until the next one starts, but its message is shown once: when
    /// something else changes later, such as a quick action, there is nothing to show.
    static func dictationToShow(_ state: DictationState, after last: DictationState) -> DictationState {
        state == last && state.isFinished ? .idle : state
    }

    /// How long a failure is shown: two sentences take longer to read than one.
    static func duration(of message: String) -> Duration {
        message.count > 100 ? longFailureDuration : failureDuration
    }

    private func hide(after delay: Duration) {
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.fadeOut()
        }
    }

    private func show(_ phase: OverlayPhase) {
        generation += 1
        model.phase = phase
        guard !panel.isVisible || panel.alphaValue < 1 else { return }

        if !panel.isVisible, let screen = NSScreen.main {
            let frame = screen.frame
            panel.setFrame(
                NSRect(x: frame.minX, y: frame.minY, width: frame.width, height: Self.height),
                display: false
            )
            panel.alphaValue = 0
            panel.orderFrontRegardless()
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.25
            panel.animator().alphaValue = 1
        }
    }

    private func fadeOut() {
        guard panel.isVisible else { return }
        generation += 1
        let fading = generation
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.35
            panel.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, self.generation == fading else { return }
                self.panel.orderOut(nil)
                self.model.phase = .hidden
                self.model.label = nil
            }
        }
    }
}
