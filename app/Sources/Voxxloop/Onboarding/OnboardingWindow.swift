import AppKit
import SwiftUI

/// Shows the first-launch guide in a normal window. The app is a menu bar app without
/// a Dock icon, so the window has to bring the app forward itself.
@MainActor
final class OnboardingWindow: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private let makeView: (OnboardingStep, @escaping () -> Void) -> OnboardingView
    private let onFinish: () -> Void

    init(
        makeView: @escaping (OnboardingStep, @escaping () -> Void) -> OnboardingView, onFinish: @escaping () -> Void
    ) {
        self.makeView = makeView
        self.onFinish = onFinish
    }

    /// - Parameter step: The page to open at. Without one, a guide that is open stays where
    ///   it is.
    func show(at step: OnboardingStep? = nil) {
        if let window {
            if let step { window.contentViewController = makeContent(at: step) }
        } else {
            let window = NSWindow(contentViewController: makeContent(at: step ?? .welcome))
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

    private func makeContent(at step: OnboardingStep) -> NSViewController {
        NSHostingController(rootView: makeView(step) { [weak self] in self?.finish() })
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
