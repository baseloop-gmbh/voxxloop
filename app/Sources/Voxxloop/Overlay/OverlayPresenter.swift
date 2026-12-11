import AppKit
import Observation
import SwiftUI

/// Shows the glow along the bottom of the screen while a dictation runs, and hides it
/// afterwards. Follows `DictationController.state` and `mode`.
@MainActor
final class OverlayPresenter {
    /// Height of the band the glow is drawn in. Taller than the glow itself, so it has
    /// room to fade out.
    static let height: CGFloat = 240
    /// Long enough to read a one-sentence notice.
    static let failureDuration: Duration = .milliseconds(2_500)
    static let cancelledDuration: Duration = .milliseconds(700)

    private let controller: DictationController
    private let model: OverlayModel
    private let panel = OverlayPanel()
    private var hideTask: Task<Void, Never>?
    /// Increases with every show and hide, so a finished fade-out never hides an
    /// overlay that was shown again meanwhile.
    private var generation = 0

    init(controller: DictationController) {
        self.controller = controller
        self.model = OverlayModel(levelMeter: controller.levelMeter)
        panel.contentView = NSHostingView(rootView: OverlayView(model: model))
    }

    func start() {
        observe()
    }

    private func observe() {
        withObservationTracking {
            apply(
                controller.state, mode: controller.mode, notice: controller.notice, context: controller.context,
                writing: controller.isWritingFromInstruction)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func apply(
        _ state: DictationState, mode: Mode?, notice: String?, context: CapturedContext?, writing: Bool
    ) {
        hideTask?.cancel()
        hideTask = nil
        model.label = OverlayLabel.text(for: state, mode: mode, notice: notice, context: context, writing: writing)

        switch state {
        case .idle where notice != nil && panel.isVisible:
            // Inserted, but with a compromise worth a sentence.
            hide(after: Self.failureDuration)
        case .idle:
            fadeOut()
        case .cancelled:
            // The glow stays as it was and fades out with the label.
            hide(after: Self.cancelledDuration)
        case .failed:
            show(.failed)
            hide(after: Self.failureDuration)
        case .recording, .transcribing, .polishing, .writing, .inserting:
            show(OverlayPhase(state))
        }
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
