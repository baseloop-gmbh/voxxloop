import AppKit
import Observation
import SwiftUI

/// Shows the glow along the bottom of the screen while a dictation runs, and hides it
/// afterwards. Follows `DictationController.state`.
@MainActor
final class OverlayPresenter {
    /// Height of the band the glow is drawn in; the glow itself is softer and lower.
    static let height: CGFloat = 160
    static let failureDuration: Duration = .milliseconds(900)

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
            apply(OverlayPhase(controller.state))
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    private func apply(_ phase: OverlayPhase) {
        hideTask?.cancel()
        hideTask = nil

        switch phase {
        case .hidden:
            fadeOut()
        case .failed:
            show(.failed)
            hideTask = Task { [weak self] in
                try? await Task.sleep(for: Self.failureDuration)
                guard !Task.isCancelled else { return }
                self?.fadeOut()
            }
        case .listening, .processing:
            show(phase)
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
            }
        }
    }
}
