import SwiftUI

/// The left side of the settings window, a glass capsule that floats inside it: the
/// brand header under the window buttons, the pages as pills, and the state of the
/// speech model at the bottom.
struct SettingsSidebar: View {
    static let width: CGFloat = 228
    /// How far the capsule stands in from the edges of the window. The closer, the rounder
    /// its corners can be while they follow those of the window.
    static let inset: CGFloat = 6
    /// The room the window buttons take at the top of the capsule.
    static let buttonsHeight: CGFloat = 50

    @Binding var selection: SettingsTab
    let status: TranscriberStatus
    let modelName: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingsBrandHeader()
                .padding(.top, Self.buttonsHeight)
                .padding(.horizontal, 14)
                .padding(.bottom, 20)
            VStack(spacing: 8) {
                ForEach(SettingsTab.allCases) { tab in
                    SettingsSidebarRow(tab: tab, isSelected: selection == tab) { selection = tab }
                }
            }
            .padding(.horizontal, 12)
            Spacer(minLength: 12)
            SettingsStatusCard(status: status, modelName: modelName)
                .padding(12)
        }
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .background(SettingsSidebarSurface())
        .padding([.leading, .vertical], Self.inset)
    }
}
