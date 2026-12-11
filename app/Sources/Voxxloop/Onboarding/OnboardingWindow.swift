import AppKit
import SwiftUI

/// Shows the first-launch guide in a normal window. The app is a menu bar app without
/// a Dock icon, so the window has to bring the app forward itself.
@MainActor
final class OnboardingWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let makeView: (@escaping () -> Void) -> OnboardingView
    private let onFinish: () -> Void

    init(makeView: @escaping (@escaping () -> Void) -> OnboardingView, onFinish: @escaping () -> Void) {
        self.makeView = makeView
        self.onFinish = onFinish
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: makeView { [weak self] in self?.finish() })
            let window = NSWindow(contentViewController: hosting)
            window.title = String(localized: "Set Up voxxloop")
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }

    private func finish() {
        window?.close()
    }

    /// Closing the window counts as done: the guide is not forced on the user again.
    /// It stays available from the menu.
    func windowWillClose(_ notification: Notification) {
        window = nil
        onFinish()
    }
}
