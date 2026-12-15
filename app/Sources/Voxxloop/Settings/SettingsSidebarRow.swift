import SwiftUI

/// One page in the settings sidebar: a glass pill with its symbol and name. The selected
/// page is a white pill with dark text and a blue symbol.
struct SettingsSidebarRow: View {
    static let height: CGFloat = 40

    let tab: SettingsTab
    let isSelected: Bool
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: 10) {
                Image(systemName: tab.symbol)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? Self.blue : Color.white.opacity(0.9))
                    .frame(width: 22)
                Text(tab.title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(isSelected ? Color(nsColor: GlassColor.navy) : Color.white.opacity(0.95))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .frame(height: Self.height)
            .background {
                Capsule(style: .circular)
                    .fill(
                        (isSelected ? Color.white : Color.white.opacity(0.11))
                            .shadow(.drop(color: .black.opacity(isSelected ? 0.22 : 0), radius: 6, y: 2)))
            }
            .overlay {
                Capsule(style: .circular).strokeBorder(Color.white.opacity(isSelected ? 0 : 0.16), lineWidth: 1)
            }
            .contentShape(Capsule(style: .circular))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The brand blue, deep enough to read on the white pill.
    private static let blue = Color(red: 0.12, green: 0.38, blue: 0.95)
}
