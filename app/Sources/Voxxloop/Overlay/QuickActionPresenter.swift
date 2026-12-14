import AppKit
import Observation
import SwiftUI

/// Shows the capsule and the cards of a quick action in a panel that takes clicks, and
/// closes them again. Follows `QuickActionController.state`.
@MainActor
final class QuickActionPresenter {
    /// The capsule sits where the dictation's label sits.
    static let bottomMargin: CGFloat = 28
    /// How long the capsule with its buttons stays after an action.
    static let doneDuration: Duration = .seconds(6)
    /// Long enough to read a one-sentence notice.
    static let noticeDuration: Duration = .milliseconds(2_500)
    /// The panel's size until the content has reported its own.
    static let firstSize = CGSize(width: 640, height: 120)
    /// A text field taller than this share of the screen cannot be kept clear.
    static let largestFieldShare: CGFloat = 0.4

    private let controller: QuickActionController
    private let target: any SelectionTarget
    private let panel = QuickActionPanel()
    private var size = CGSize.zero
    private var hideTask: Task<Void, Never>?
    private var outsideClicks: Any?
    private lazy var keys = QuickActionKeyMonitor { [weak self] key in self?.pressed(key) }

    init(controller: QuickActionController, target: any SelectionTarget) {
        self.controller = controller
        self.target = target
        let view = QuickActionOverlayView(controller: controller) { [weak self] size in
            self?.resize(to: size)
        }
        let hosting = FirstMouseHostingView(rootView: view)
        // The panel follows the content, not the other way round.
        hosting.sizingOptions = []
        panel.contentView = hosting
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
        hideTask?.cancel()
        hideTask = nil
        keys.activate(QuickActionKey.keys(for: state, card: card))
        switch state {
        case .idle:
            hide()
        case .choosing, .running, .preview, .listening, .inserting:
            show()
        case .done, .undone:
            show()
            // An open card stays until it is closed.
            if card == nil {
                dismiss(after: Self.doneDuration)
            }
        case .notice, .failed:
            show()
            dismiss(after: Self.noticeDuration)
        }
    }

    private func dismiss(after delay: Duration) {
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            // The capsule stays while the pointer is on it.
            while let self, !Task.isCancelled, self.panel.frame.contains(NSEvent.mouseLocation) {
                try? await Task.sleep(for: .milliseconds(500))
            }
            guard !Task.isCancelled else { return }
            self?.controller.dismiss()
        }
    }

    private func show() {
        if !panel.isVisible {
            place()
            panel.orderFrontRegardless()
        }
        if outsideClicks == nil {
            // A click anywhere else closes the overlay and still reaches the app.
            outsideClicks = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
                [weak self] _ in
                Task { @MainActor in self?.clickedOutside() }
            }
        }
    }

    private func hide() {
        panel.orderOut(nil)
        if let outsideClicks {
            NSEvent.removeMonitor(outsideClicks)
            self.outsideClicks = nil
        }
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

    private func resize(to size: CGSize) {
        guard size != self.size else { return }
        self.size = size
        if panel.isVisible {
            place()
        }
    }

    private func place() {
        guard let screen = NSScreen.main else { return }
        // Before the content was laid out once, any size with room for it will do; the
        // content sits at the bottom of the panel and reports its real size right away.
        let size = size.width > 0 ? size : Self.firstSize
        let frame = Self.placement(
            size: size, screen: screen.frame, visible: screen.visibleFrame, field: target.fieldFrame)
        panel.setFrame(frame, display: true)
    }

    /// Bottom centre of the screen, like the dictation's label. If that would cover the
    /// text field the user works in, just above the field, as long as the field is
    /// small enough to leave room there.
    static func placement(size: CGSize, screen: CGRect, visible: CGRect, field: CGRect?) -> CGRect {
        let inset = QuickActionOverlayView.padding
        var rect = CGRect(
            x: screen.midX - size.width / 2, y: screen.minY + bottomMargin - inset, width: size.width,
            height: size.height)
        // What is drawn, without the room for shadows.
        let content = rect.insetBy(dx: inset, dy: inset)
        if let field, field.intersects(content), field.height <= screen.height * largestFieldShare {
            let above = field.maxY + 8 - inset
            if above + size.height <= visible.maxY {
                rect.origin.y = above
            }
        }
        return rect
    }

    private func pressed(_ key: QuickActionKey) {
        switch key {
        case .undo: controller.undo()
        case .redo: controller.redo()
        case .again: Task { await controller.again() }
        case .changes: controller.toggleChanges()
        case .apply: Task { await controller.apply() }
        case .escape: controller.escape()
        }
    }
}
