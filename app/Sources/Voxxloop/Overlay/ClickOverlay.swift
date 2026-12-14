import AppKit
import SwiftUI

/// The part of the overlay that takes clicks: a panel at the bottom centre of the screen
/// that is as large as its content, keeps clear of the text field the user works in and
/// closes on a click anywhere else. It never takes keyboard focus (`QuickActionPanel`).
/// Quick actions and the review of a dictation each show theirs in one.
@MainActor
final class ClickOverlay {
    /// The content sits where the dictation's label sits.
    static let bottomMargin: CGFloat = 28
    /// Room around the content for its shadows.
    static let padding: CGFloat = 14
    /// The panel's size until the content has reported its own.
    static let firstSize = CGSize(width: 640, height: 120)
    /// A text field taller than this share of the screen cannot be kept clear.
    static let largestFieldShare: CGFloat = 0.4

    /// Called for a click outside the panel. The click still reaches the app.
    var onOutsideClick: @MainActor () -> Void = {}

    private let panel = QuickActionPanel()
    private let fieldFrame: @MainActor () -> CGRect?
    private var size = CGSize.zero
    private var timer: Task<Void, Never>?
    private var outsideClicks: Any?

    /// - Parameter fieldFrame: The frame of the text field to keep clear, origin bottom
    ///   left, if it is known.
    init(fieldFrame: @escaping @MainActor () -> CGRect?) {
        self.fieldFrame = fieldFrame
    }

    /// - Parameter content: Sits at the bottom of the panel and reports the size it needs
    ///   with `resize(to:)`.
    func setContent(_ content: some View) {
        let hosting = FirstMouseHostingView(rootView: content)
        // The panel follows the content, not the other way round.
        hosting.sizingOptions = []
        panel.contentView = hosting
    }

    func show() {
        if !panel.isVisible {
            place()
            panel.orderFrontRegardless()
        }
        if outsideClicks == nil {
            outsideClicks = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) {
                [weak self] _ in
                Task { @MainActor in self?.onOutsideClick() }
            }
        }
    }

    func hide() {
        panel.orderOut(nil)
        if let outsideClicks {
            NSEvent.removeMonitor(outsideClicks)
            self.outsideClicks = nil
        }
    }

    func resize(to size: CGSize) {
        guard size != self.size else { return }
        self.size = size
        if panel.isVisible {
            place()
        }
    }

    /// Calls `action` after `delay`, and later than that while the pointer is on the
    /// panel. Replaces a wait that is still running.
    func after(_ delay: Duration, _ action: @escaping @MainActor () -> Void) {
        timer?.cancel()
        timer = Task { [weak self] in
            try? await Task.sleep(for: delay)
            while let self, !Task.isCancelled, self.panel.frame.contains(NSEvent.mouseLocation) {
                try? await Task.sleep(for: .milliseconds(500))
            }
            guard !Task.isCancelled else { return }
            action()
        }
    }

    func cancelTimer() {
        timer?.cancel()
        timer = nil
    }

    private func place() {
        guard let screen = NSScreen.main else { return }
        // Before the content was laid out once, any size with room for it will do; the
        // content sits at the bottom of the panel and reports its real size right away.
        let size = size.width > 0 ? size : Self.firstSize
        let frame = Self.placement(size: size, screen: screen.frame, visible: screen.visibleFrame, field: fieldFrame())
        panel.setFrame(frame, display: true)
    }

    /// Bottom centre of the screen, like the dictation's label. If that would cover the
    /// text field the user works in, just above the field, as long as the field is
    /// small enough to leave room there.
    static func placement(size: CGSize, screen: CGRect, visible: CGRect, field: CGRect?) -> CGRect {
        var rect = CGRect(
            x: screen.midX - size.width / 2, y: screen.minY + bottomMargin - padding, width: size.width,
            height: size.height)
        // What is drawn, without the room for shadows.
        let content = rect.insetBy(dx: padding, dy: padding)
        if let field, field.intersects(content), field.height <= screen.height * largestFieldShare {
            let above = field.maxY + 8 - padding
            if above + size.height <= visible.maxY {
                rect.origin.y = above
            }
        }
        return rect
    }
}
