import AppKit
import SwiftUI

/// Makes the settings window's title bar transparent and as tall as a toolbar, and lets
/// the content reach under it: the window buttons then sit inside the top of the
/// sidebar capsule, and the glass runs to the top edge.
struct SettingsWindowChrome: NSViewRepresentable {
    /// Receives the height of the title bar once the window has it.
    let onTitleBarHeight: (CGFloat) -> Void

    func makeNSView(context: Context) -> NSView {
        WindowView(onTitleBarHeight: onTitleBarHeight)
    }

    func updateNSView(_ view: NSView, context: Context) {}

    private final class WindowView: NSView {
        private let onTitleBarHeight: (CGFloat) -> Void

        init(onTitleBarHeight: @escaping (CGFloat) -> Void) {
            self.onTitleBarHeight = onTitleBarHeight
            super.init(frame: .zero)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            fatalError("init(coder:) has not been implemented")
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard let window else { return }
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.styleMask.insert(.fullSizeContentView)
            window.isMovableByWindowBackground = false
            // An empty toolbar: it gives the title bar its height, which moves the window
            // buttons down and in from the corner.
            if window.toolbar == nil {
                let toolbar = NSToolbar(identifier: "de.baseloop.voxxloop.settings")
                toolbar.showsBaselineSeparator = false
                window.toolbar = toolbar
            }
            window.toolbarStyle = .unified
            // After this turn of the run loop, when the toolbar has its place.
            Task { @MainActor [weak self, weak window] in
                guard let self, let window else { return }
                // SwiftUI may have shown the title again with the toolbar.
                window.titleVisibility = .hidden
                onTitleBarHeight(window.frame.height - window.contentLayoutRect.height)
            }
        }
    }
}
