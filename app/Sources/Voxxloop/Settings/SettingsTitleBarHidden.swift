import SwiftUI

/// Keeps the background and the title of the settings window's title bar away. Setting
/// `titlebarAppearsTransparent` and `titleVisibility` on the window is not enough: with a
/// toolbar SwiftUI takes both back and draws them over the top of the sidebar.
struct SettingsTitleBarHidden: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15, *) {
            content
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
                .toolbar(removing: .title)
        } else {
            content
                .toolbarBackground(.hidden, for: .windowToolbar)
        }
    }
}

extension View {
    func settingsTitleBarHidden() -> some View {
        modifier(SettingsTitleBarHidden())
    }
}
